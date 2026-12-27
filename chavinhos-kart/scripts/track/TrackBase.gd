class_name TrackBase
extends Node3D
## Base de uma pista procedural. A subclasse define a linha central (_make_centerline) e o
## cenário (_build_scenery); aqui são gerados chão, asfalto, zebras, paredes com colisão,
## linha de largada, caixas de item, grid de largada e ambiente/iluminação.
## Camadas de física: 1 = mundo (chão), 2 = paredes.

@export var road_half_width: float = 9.0
@export var wall_offset: float = 15.0
@export var track_title: String = "Pista"

var path: TrackPath
var start_transforms: Array[Transform3D] = []
var item_box_dists: Array[float] = [0.08, 0.28, 0.5, 0.72, 0.9]

# Cores do tema (a subclasse pode sobrescrever em _init_theme)
var ground_color: Color = Color(0.55, 0.4, 0.26)
var road_color: Color = Color(0.3, 0.3, 0.34)
var wall_colors: Array[Color] = [Color(0.88, 0.72, 0.5), Color(0.78, 0.5, 0.35)]
var curb_colors: Array[Color] = [Color(0.85, 0.15, 0.15), Color(0.95, 0.95, 0.95)]
var ambient_color: Color = Color(0, 0, 0, 0) # com alfa > 0, clareia as sombras com esta cor (pistas noturnas)
var dust_color: Color = Color(0.6, 0.46, 0.3, 0.8) # poeira fora da pista
var curb_glow: float = 0.0
var line_color: Color = Color(0.95, 0.9, 0.6)
var gate_color: Color = Color(0.75, 0.2, 0.2)
var sky_top: Color = Color(0.25, 0.45, 0.8)
var sky_horizon: Color = Color(0.95, 0.7, 0.45)
var sun_color: Color = Color(1.0, 0.88, 0.7)
var sun_energy: float = 1.25
var ambient_energy: float = 0.9
var fog_density: float = 0.0012
var indoor: bool = false           # sem céu: fundo de cor sólida e luz fraca
var offroad_factor: float = 0.55   # multiplicador de velocidade fora da pista
var wall_height: float = 2.4
var description: String = ""
var solid_scenery: bool = false     # o cenário tem obstáculos com colisão (arena)


func _ready() -> void:
	_init_theme()
	KartVisuals.dust_color = dust_color
	path = TrackPath.new(_make_centerline(), road_half_width)
	var boxes: Array[float] = []
	for f in item_box_dists:
		boxes.append(f * path.length)
	if not solid_scenery:
		path.wall_limit = wall_offset # a arena não tem percurso: sem rampa nem faixa de turbo
		path.place_features(boxes, 3 if path.length > 700.0 else 2)
	_build_ground()
	_build_walls()
	_build_ramps()
	_build_item_boxes()
	_compute_grid()
	if NetworkManager.is_headless() and not solid_scenery:
		return # servidor: só o que tem física
	_build_environment()
	_build_road()
	_build_pads()
	_build_start_line()
	_build_scenery()
	_merge_scenery()
	PhotoCam.attach(self)


## Cenário estático vira poucas malhas (o navegador aguenta bem menos objetos que o PC).
func _merge_scenery() -> void:
	for n in get_children():
		if n.name in ["Houses", "Props", "Fountain", "Scenery", "StartLine"] and n is Node3D:
			ProcMesh.merge_meshes(n as Node3D)


# ---------- a sobrescrever

func _init_theme() -> void:
	pass


func _make_centerline() -> PackedVector3Array:
	return PackedVector3Array()


func _build_scenery() -> void:
	pass


# ---------- ambiente

func _build_environment() -> void:
	var env := Environment.new()
	if indoor:
		env.background_mode = Environment.BG_COLOR
		env.background_color = sky_top
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = sky_horizon
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = sky_top
		sky_mat.sky_horizon_color = sky_horizon
		sky_mat.ground_horizon_color = sky_horizon
		sky_mat.ground_bottom_color = ground_color.darkened(0.4)
		sky_mat.sun_angle_max = 25.0
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	if ambient_color.a > 0.0:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = sky_horizon
	env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = not indoor
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200.0, 2.0, 1200.0)
	shape.shape = box
	shape.position = Vector3(0, -1.0, 0)
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1200.0, 1200.0)
	plane.subdivide_width = 23  # triângulos menores: profundidade mais precisa no celular
	plane.subdivide_depth = 23
	mesh.mesh = plane
	mesh.position.y = -0.06     # abaixo do asfalto, senão os dois "brigam" e a pista some
	mesh.material_override = ProcMesh.mat(ground_color, 1.0)
	body.add_child(mesh)


# ---------- malhas de faixa (ribbon) ao longo da linha central

func _ribbon_mesh(inner: float, outer: float, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.count:
		var j: int = (i + 1) % path.count
		var a: Vector3 = path.points[i]
		var b: Vector3 = path.points[j]
		var ra: Vector3 = path.tangents[i].cross(Vector3.UP)
		var rb: Vector3 = path.tangents[j].cross(Vector3.UP)
		var up := Vector3(0, y, 0)
		var a0: Vector3 = a + ra * inner + up
		var a1: Vector3 = a + ra * outer + up
		var b0: Vector3 = b + rb * inner + up
		var b1: Vector3 = b + rb * outer + up
		_quad(st, a0, a1, b1, b0, Vector3.UP)
	return st.commit()


func _flat_mat(color: Color, rough: float = 0.95, glow: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = ProcMesh.mat(color, rough, 0.0, glow).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _build_road() -> void:
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = _ribbon_mesh(-road_half_width, road_half_width, 0.03)
	road.material_override = _flat_mat(road_color)
	add_child(road)
	# zebras vermelhas/brancas nas bordas (segmentos alternados)
	var red := SurfaceTool.new()
	var white := SurfaceTool.new()
	red.begin(Mesh.PRIMITIVE_TRIANGLES)
	white.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.count:
		var st: SurfaceTool = red if (i / 2) % 2 == 0 else white
		var j: int = (i + 1) % path.count
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = path.points[i]
			var b: Vector3 = path.points[j]
			var ra: Vector3 = path.tangents[i].cross(Vector3.UP) * side
			var rb: Vector3 = path.tangents[j].cross(Vector3.UP) * side
			var up := Vector3(0, 0.05, 0)
			var a0: Vector3 = a + ra * road_half_width + up
			var a1: Vector3 = a + ra * (road_half_width + 1.0) + up
			var b0: Vector3 = b + rb * road_half_width + up
			var b1: Vector3 = b + rb * (road_half_width + 1.0) + up
			_quad(st, a0, a1, b1, b0, Vector3.UP)
	for pair: Array in [[red, curb_colors[0]], [white, curb_colors[1]]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (pair[0] as SurfaceTool).commit()
		mi.material_override = _flat_mat(pair[1] as Color, 0.8, curb_glow)
		add_child(mi)
	# linha central tracejada
	var dash := SurfaceTool.new()
	dash.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d: float = 0.0
	while d < path.length:
		var p0: Vector3 = path.point_at(d)
		var p1: Vector3 = path.point_at(d + 4.0)
		var r0: Vector3 = path.right_at(d) * 0.22
		var r1: Vector3 = path.right_at(d + 4.0) * 0.22
		var up := Vector3(0, 0.06, 0)
		_quad(dash, p0 - r0 + up, p0 + r0 + up, p1 + r1 + up, p1 - r1 + up, Vector3.UP)
		d += 11.0
	var dm := MeshInstance3D.new()
	dm.mesh = dash.commit()
	dm.material_override = _flat_mat(line_color, 0.8, curb_glow)
	add_child(dm)


# ---------- paredes (visual + colisão)

func _build_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	var sts: Array[SurfaceTool] = []
	for c in wall_colors:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	# acima do muro continua uma barreira invisível, só para karts: ninguém pula para fora
	var fence := PackedVector3Array()
	var faces: Array[PackedVector3Array] = []
	for c in wall_colors:
		faces.append(PackedVector3Array())
	var height: float = wall_height
	for i in path.count:
		var j: int = (i + 1) % path.count
		var part: int = (i / 5) % sts.size()
		var st: SurfaceTool = sts[part]
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = path.points[i] + path.tangents[i].cross(Vector3.UP) * side * wall_offset
			var b: Vector3 = path.points[j] + path.tangents[j].cross(Vector3.UP) * side * wall_offset
			var n: Vector3 = (path.points[i] - a).normalized() # aponta para a pista
			n.y = 0.0
			var a_top: Vector3 = a + Vector3(0, height, 0)
			var b_top: Vector3 = b + Vector3(0, height, 0)
			var foot := Vector3(0, -0.1, 0) # entra no chão para não deixar fresta
			_quad(st, a + foot, a_top, b_top, b + foot, n)
			for v: Vector3 in [a, a_top, b_top, a, b_top, b]:
				faces[part].append(v)
			var up := Vector3(0, 14.0, 0)
			fence.append_array(PackedVector3Array([a, a + up, b + up, a, b + up, b]))
	for k in sts.size():
		var mesh: ArrayMesh = sts[k].commit()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _flat_mat(wall_colors[k], 0.9)
		body.add_child(mi)
		var shape := CollisionShape3D.new()
		var concave: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		concave.set_faces(faces[k])
		concave.backface_collision = true
		shape.shape = concave
		body.add_child(shape)
	var fence_body := StaticBody3D.new()
	fence_body.name = "Fence"
	fence_body.collision_layer = 32
	fence_body.collision_mask = 0
	add_child(fence_body)
	var fence_shape := CollisionShape3D.new()
	var fence_faces := ConcavePolygonShape3D.new()
	fence_faces.set_faces(fence)
	fence_faces.backface_collision = true
	fence_shape.shape = fence_faces
	fence_body.add_child(fence_shape)


# ---------- rampas e faixas de turbo

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)


## Triângulo com a frente virada para `n` (senão a luz bate pelo lado de trás e ele fica escuro).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var flip: bool = (b - a).cross(c - a).dot(n) > 0.0 # no Godot a frente é no sentido horário
	for v: Vector3 in ([a, c, b] if flip else [a, b, c]):
		st.set_normal(n)
		st.add_vertex(v)


func _surface(parent: Node3D, st: SurfaceTool, material: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	parent.add_child(mi)


## Rampa da largura da pista: sobe 1,5 m e lança o kart (o pulo fica no KartController).
func _build_ramps() -> void:
	var w: float = road_half_width
	var l: float = TrackPath.RAMP_LENGTH
	var h: float = TrackPath.RAMP_HEIGHT
	for r in path.ramps:
		var body := StaticBody3D.new()
		body.name = "Ramp"
		body.collision_layer = 1
		body.collision_mask = 0
		body.transform = Transform3D(Basis.looking_at(path.tangent_at(r + l * 0.5), Vector3.UP), path.point_at(r))
		add_child(body)
		var cs := CollisionShape3D.new()
		var wedge := ConvexPolygonShape3D.new()
		wedge.points = PackedVector3Array([Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(-w, 0, -l),
			Vector3(w, 0, -l), Vector3(-w, h, -l), Vector3(w, h, -l)])
		cs.shape = wedge
		body.add_child(cs)
		if NetworkManager.is_headless():
			continue
		var light := SurfaceTool.new()
		var dark := SurfaceTool.new()
		light.begin(Mesh.PRIMITIVE_TRIANGLES)
		dark.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n: Vector3 = Vector3(0, l, h).normalized()
		var strips: int = 6
		for i in strips:
			var t0: float = float(i) / float(strips)
			var t1: float = float(i + 1) / float(strips)
			_quad(light if i % 2 == 0 else dark,
				Vector3(-w, h * t0 + 0.07, -l * t0), Vector3(w, h * t0 + 0.07, -l * t0),
				Vector3(w, h * t1 + 0.07, -l * t1), Vector3(-w, h * t1 + 0.07, -l * t1), n)
		_quad(dark, Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(w, h + 0.07, -l), Vector3(-w, h + 0.07, -l), Vector3(0, 0, -1))
		for sx: float in [-1.0, 1.0]:
			_tri(dark, Vector3(w * sx, 0, 0), Vector3(w * sx, 0, -l), Vector3(w * sx, h + 0.07, -l), Vector3(sx, 0, 0))
		_surface(body, light, _flat_mat(Color(0.98, 0.72, 0.15), 0.7))
		_surface(body, dark, _flat_mat(Color(0.2, 0.22, 0.3), 0.8))


## Faixas de turbo: três setas brilhantes no chão.
func _build_pads() -> void:
	for p in path.pads:
		var d: float = float(p["d"])
		var root := Node3D.new()
		root.name = "BoostPad"
		root.transform = Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP), path.point_at(d) + path.right_at(d) * float(p["lat"]))
		add_child(root)
		var w: float = TrackPath.PAD_HALF_WIDTH
		var l: float = TrackPath.PAD_LENGTH
		var base := SurfaceTool.new()
		base.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad(base, Vector3(-w, 0.08, 0), Vector3(w, 0.08, 0), Vector3(w, 0.08, -l), Vector3(-w, 0.08, -l), Vector3.UP)
		_surface(root, base, _flat_mat(Color(0.1, 0.16, 0.4), 0.6))
		var arrows := SurfaceTool.new()
		arrows.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 3:
			var z: float = -0.4 - 1.8 * float(i)
			for sx: float in [-1.0, 1.0]:
				_quad(arrows, Vector3(sx * (w - 0.4), 0.11, z), Vector3(0, 0.11, z - 1.0),
					Vector3(0, 0.11, z - 1.9), Vector3(sx * (w - 0.4), 0.11, z - 0.9), Vector3.UP)
		var glow: StandardMaterial3D = ProcMesh.mat(Color(0.25, 0.95, 1.0), 0.4, 0.0, 1.2).duplicate() as StandardMaterial3D
		glow.cull_mode = BaseMaterial3D.CULL_DISABLED
		_surface(root, arrows, glow)


# ---------- largada / chegada

func _build_start_line() -> void:
	var origin: Vector3 = path.point_at(0.0)
	var tangent: Vector3 = path.tangent_at(0.0)
	var root := Node3D.new()
	root.name = "StartLine"
	root.transform = Transform3D(Basis.looking_at(tangent, Vector3.UP), origin)
	add_child(root)
	var cols: int = int(road_half_width * 2.0 / 1.5)
	for cx in cols:
		for rz in 2:
			var white: bool = (cx + rz) % 2 == 0
			ProcMesh.box(root, Vector3(1.5, 0.05, 1.5),
				Vector3(-road_half_width + 0.75 + 1.5 * float(cx), 0.07, -0.75 + 1.5 * float(rz)),
				Color(0.95, 0.95, 0.95) if white else Color(0.08, 0.08, 0.08), Vector3.ZERO, 0.8)
	# pórtico
	for sx: float in [-1.0, 1.0]:
		ProcMesh.box(root, Vector3(0.6, 7.0, 0.6), Vector3(sx * (road_half_width + 1.5), 3.5, 0), gate_color)
	ProcMesh.box(root, Vector3((road_half_width + 1.5) * 2.0 + 0.6, 1.4, 0.5), Vector3(0, 7.0, 0), Color(0.15, 0.15, 0.2))
	var banner := Label3D.new()
	banner.text = "LARGADA / CHEGADA"
	banner.font_size = 96
	banner.pixel_size = 0.012
	banner.modulate = Color(1.0, 0.9, 0.3)
	banner.outline_modulate = Color.BLACK
	banner.outline_size = 14
	banner.position = Vector3(0, 7.0, 0.3)
	root.add_child(banner)
	var back := banner.duplicate() as Label3D
	back.position = Vector3(0, 7.0, -0.3)
	back.rotation.y = PI
	root.add_child(back)


func _build_item_boxes() -> void:
	var scene: PackedScene = load("res://scenes/items/ItemBox.tscn") as PackedScene
	if scene == null:
		return
	var holder := Node3D.new()
	holder.name = "ItemBoxes"
	add_child(holder)
	for f in item_box_dists:
		var d: float = f * path.length
		for lane: float in [-5.0, 0.0, 5.0]:
			var box: Node3D = scene.instantiate() as Node3D
			holder.add_child(box)
			box.global_position = path.point_at(d) + path.right_at(d) * lane


func _compute_grid() -> void:
	start_transforms.clear()
	for slot in Global.TOTAL_RACERS:
		var row: int = slot / 2
		var col: int = slot % 2
		var d: float = path.length - 7.0 - 6.5 * float(row) - (3.0 if col == 1 else 0.0)
		var lateral: float = -3.2 if col == 0 else 3.2
		var pos: Vector3 = path.point_at(d) + path.right_at(d) * lateral + Vector3(0, 0.25, 0)
		start_transforms.append(Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP), pos))


# ---------- utilitário para o cenário

## Lado (+1 = direita da pista, -1 = esquerda) que fica longe do centro do mapa.
func outside_side(d: float) -> float:
	var p: Vector3 = path.point_at(d)
	var flat_out: Vector3 = Vector3(p.x, 0.0, p.z).normalized()
	return 1.0 if path.right_at(d).dot(flat_out) > 0.0 else -1.0


## Posição do lado de fora da parede (lado oposto ao centro do mapa).
func outside_point(d: float, extra: float) -> Vector3:
	return path.point_at(d) + path.right_at(d) * outside_side(d) * (wall_offset + extra)
