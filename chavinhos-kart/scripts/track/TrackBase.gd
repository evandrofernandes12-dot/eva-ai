class_name TrackBase
extends Node3D
## Base de uma pista procedural. A subclasse define a linha central (_make_centerline) e o
## cenário (_build_scenery); aqui são gerados chão, asfalto, zebras, paredes com colisão,
## linha de largada, caixas de item, grid de largada e ambiente/iluminação.
## Camadas de física: 1 = mundo (chão), 2 = paredes.

const OBSTACLE_RADIUS: float = 1.5
const RAMP_KINDS: Array[String] = ["madeira", "ferro", "pedra"]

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
# Texturas (fotos reais) e natureza
var ground_tex: String = "terra.jpg"
var ground_meters: float = 5.0
var ground_tint: Color = Color.WHITE
var road_tex: String = "asfalto.jpg"
var road_meters: float = 5.0
var road_tint: Color = Color.WHITE
var wall_tex: String = "n_reboco.jpg"
var sky_photo: String = ""             # foto 360 do céu
var sky_sun: Vector2 = Vector2(0.6, 45.0) # onde está o sol na foto: fração da volta e altura em graus
var grass_density: float = 0.0         # tufos por metro de pista
var grass_tint: Color = Color.WHITE
var stone_density: float = 0.35
var rock_tint: Color = Color.WHITE
var leaf_tint: Color = Color.WHITE
var tree_count: int = 0
var hill_tint: Color = Color(0, 0, 0, 0) # com alfa > 0, põe morros em volta
var green_is_leaf: bool = true
var obstacle_kinds: Array[String] = ["pedra", "tronco", "caixotes"]
var slide_colors: Array[Color] = [Color(0.95, 0.75, 0.1), Color(0.9, 0.25, 0.15)] # tobogã: escorregador e laterais
var gravity: float = 1.0            # 1 = normal; menos que isso deixa os pulos mais longos
var solid_scenery: bool = false     # o cenário tem obstáculos com colisão (arena)


func _ready() -> void:
	_init_theme()
	KartVisuals.dust_color = dust_color
	path = TrackPath.new(_make_centerline(), road_half_width)
	path.gravity = gravity
	var boxes: Array[float] = []
	for f in item_box_dists:
		boxes.append(f * path.length)
	if not solid_scenery:
		path.wall_limit = wall_offset # a arena não tem percurso: sem rampa nem faixa de turbo
		path.place_features(boxes, 3 if path.length > 700.0 else 2)
		path.place_obstacles(obstacle_kinds.size(), OBSTACLE_RADIUS)
	_build_ground()
	_build_walls()
	_build_ramps()
	_build_slide()
	_build_obstacles()
	_build_item_boxes()
	_compute_grid()
	if NetworkManager.is_headless() and not solid_scenery:
		return # servidor: só o que tem física
	_build_environment()
	_build_road()
	_build_pads()
	_build_start_line()
	_build_scenery()
	_build_nature()
	_merge_scenery()
	PhotoCam.attach(self)


## Cenário estático vira poucas malhas (o navegador aguenta bem menos objetos que o PC).
func _merge_scenery() -> void:
	for n in get_children():
		if n.name in ["Houses", "Props", "Fountain", "Scenery", "StartLine", "Hills"] and n is Node3D:
			if n.name != "StartLine":
				_skin(n)
			ProcMesh.merge_meshes(n as Node3D)


## Dá textura de verdade às peças de cor lisa do cenário: madeira, telha, reboco, metal, concreto ou folhas.
func _skin(node: Node) -> void:
	for c in node.get_children():
		_skin(c)
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi == null:
		return
	var m: StandardMaterial3D = mi.material_override as StandardMaterial3D
	if m == null or m.albedo_texture != null or m.emission_enabled or m.albedo_color.a < 0.99 or m.roughness < 0.55 \
			or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	var c: Color = m.albedo_color
	var file: String = "n_reboco.jpg"
	var meters: float = 5.0
	if m.metallic >= 0.2:
		file = "n_metal.jpg"
		meters = 4.0
	elif c.s < 0.16:
		pass
	elif c.h > 0.2 and c.h < 0.45 and green_is_leaf:
		file = "n_folhas.jpg"
		meters = 1.6
	elif c.h < 0.05 and c.s > 0.6:
		file = "n_telha.jpg"
		meters = 6.0
	elif c.h < 0.12 and c.v < 0.7:
		file = "n_madeira.jpg"
		meters = 3.0
	mi.material_override = ProcMesh.tex_mat(file, _boost(c), meters, m.roughness, m.metallic)


## As texturas neutras têm brilho médio de 80%: compensa para manter a cor escolhida.
func _boost(c: Color) -> Color:
	return Color(minf(c.r * 1.2, 1.0), minf(c.g * 1.2, 1.0), minf(c.b * 1.2, 1.0))


func _build_nature() -> void:
	if solid_scenery:
		return
	var green := Node3D.new()
	green.name = "Nature"
	add_child(green)
	Nature.borders(self, green)
	if tree_count > 0:
		Nature.trees(self, green, tree_count, wall_offset + 22.0)
	if hill_tint.a > 0.0:
		var far := Node3D.new()
		far.name = "Hills"
		add_child(far)
		Nature.hills(self, far)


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
		if sky_photo != "":
			var photo := PanoramaSkyMaterial.new()
			photo.panorama = ProcMesh.texture(sky_photo)
			sky.radiance_size = Sky.RADIANCE_SIZE_128
			sky.sky_material = photo
			env.fog_sky_affect = 0.0
			sun_energy *= 0.78 # a foto já clareia bastante as sombras
			ambient_energy *= 0.55
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	if ambient_color.a > 0.0:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	polish(env)
	env.fog_enabled = true
	env.fog_light_color = sky_horizon
	env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	if sky_photo != "" and not indoor: # a luz vem de onde o sol está na foto
		sun.rotation = Vector3(-deg_to_rad(maxf(sky_sun.y, 24.0)), PI - sky_sun.x * TAU, 0.0)
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = not indoor
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS # metade do custo no celular
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


## Acabamento de imagem usado em todas as cenas: cores de cinema e brilho em volta do que é luminoso.
static func polish(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE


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
	if NetworkManager.is_headless():
		return
	var mesh := MeshInstance3D.new()
	mesh.mesh = _ground_mesh()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position.y = -0.06     # abaixo do asfalto, senão os dois "brigam" e a pista some
	var m: StandardMaterial3D = ProcMesh.tex_mat(ground_tex, ground_tint, ground_meters, 1.0).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	mesh.material_override = m
	body.add_child(mesh)


## Chão em quadrados pequenos (profundidade precisa no celular) com manchas claras e escuras, para a foto não parecer repetida.
func _ground_mesh() -> ArrayMesh:
	var lines := PackedFloat32Array([-1600.0, -1100.0, -800.0])
	for i in 101:
		lines.append(-600.0 + 12.0 * float(i))
	lines.append_array(PackedFloat32Array([800.0, 1100.0, 1600.0]))
	var noise := FastNoiseLite.new()
	noise.seed = 8
	noise.frequency = 0.018
	var n: int = lines.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for z in n:
		for x in n:
			verts.append(Vector3(lines[x], 0, lines[z]))
			normals.append(Vector3.UP)
			uvs.append(Vector2(lines[x], lines[z]))
			var k: float = clampf(0.86 + noise.get_noise_2d(lines[x], lines[z]) * 0.42, 0.6, 1.0)
			colors.append(Color(k, k, k * 0.97))
			if x < n - 1 and z < n - 1:
				var i: int = z * n + x
				index.append_array(PackedInt32Array([i, i + 1, i + n + 1, i, i + n + 1, i + n]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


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


## Piso da pista com textura e desgaste: trilho escuro de pneu nas faixas e beiradas empoeiradas.
func _road_mesh() -> ArrayMesh:
	var cuts: Array[float] = [-1.0, -0.88, -0.55, -0.38, -0.2, 0.0, 0.2, 0.38, 0.55, 0.88, 1.0]
	var tone: Array[float] = [0.72, 0.95, 0.96, 0.74, 0.92, 1.0, 0.92, 0.74, 0.96, 0.95, 0.72]
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.03
	var n: int = cuts.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for i in path.count + 1:
		var c: int = i % path.count
		var right: Vector3 = path.tangents[c].cross(Vector3.UP)
		for k in n:
			var lat: float = cuts[k] * road_half_width
			verts.append(path.points[c] + right * lat + Vector3(0, 0.03, 0))
			normals.append(Vector3.UP)
			uvs.append(Vector2(lat, path.cum[i]))
			var v: float = clampf(tone[k] + noise.get_noise_2d(path.cum[i], lat * 3.0) * 0.22, 0.55, 1.0)
			colors.append(Color(v, v, v))
			if i < path.count and k < n - 1:
				var a: int = i * n + k
				index.append_array(PackedInt32Array([a, a + n, a + n + 1, a, a + n + 1, a + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func _build_road() -> void:
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = _road_mesh()
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var asphalt: StandardMaterial3D = ProcMesh.tex_mat(road_tex, road_tint, road_meters, 0.92).duplicate() as StandardMaterial3D
	asphalt.vertex_color_use_as_albedo = true
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	road.material_override = asphalt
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
			var u0: float = path.cum[i]
			var u1: float = path.cum[i + 1]
			_quad(st, a + foot, a_top, b_top, b + foot, n, PackedVector2Array([Vector2(u0, 0), Vector2(u0, -height), Vector2(u1, -height), Vector2(u1, 0)]))
			var cap: Vector3 = -n * 0.45 # topo do muro, com espessura
			_quad(st, a_top, a_top + cap, b_top + cap, b_top, Vector3.UP, PackedVector2Array([Vector2(u0, 0), Vector2(u0, 0.45), Vector2(u1, 0.45), Vector2(u1, 0)]))
			_quad(st, a + cap + foot, a_top + cap, b_top + cap, b + cap + foot, -n, PackedVector2Array([Vector2(u0, 0), Vector2(u0, -height), Vector2(u1, -height), Vector2(u1, 0)]))
			for v: Vector3 in [a, a_top, b_top, a, b_top, b]:
				faces[part].append(v)
			var up := Vector3(0, 14.0, 0)
			fence.append_array(PackedVector3Array([a, a + up, b + up, a, b + up, b]))
	for k in sts.size():
		var mesh: ArrayMesh = sts[k].commit()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _two_sided(ProcMesh.tex_mat(wall_tex, _boost(wall_colors[k]), 4.0, 0.9))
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

func _two_sided(m: StandardMaterial3D) -> StandardMaterial3D:
	var out: StandardMaterial3D = m.duplicate() as StandardMaterial3D
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	return out


## `uv` = posição de cada canto na textura, em metros (vazio: calcula pela posição).
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv: PackedVector2Array = PackedVector2Array()) -> void:
	if uv.is_empty():
		uv = PackedVector2Array([ProcMesh.box_uv(a, n), ProcMesh.box_uv(b, n), ProcMesh.box_uv(c, n), ProcMesh.box_uv(d, n)])
	_tri(st, a, b, c, n, PackedVector2Array([uv[0], uv[1], uv[2]]))
	_tri(st, a, c, d, n, PackedVector2Array([uv[0], uv[2], uv[3]]))


## Triângulo com a frente virada para `n` (senão a luz bate pelo lado de trás e ele fica escuro).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, uv: PackedVector2Array = PackedVector2Array()) -> void:
	if uv.is_empty():
		uv = PackedVector2Array([ProcMesh.box_uv(a, n), ProcMesh.box_uv(b, n), ProcMesh.box_uv(c, n)])
	var flip: bool = (b - a).cross(c - a).dot(n) > 0.0 # no Godot a frente é no sentido horário
	var pts: Array[Vector3] = [a, b, c]
	for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(pts[i])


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
		_dress_ramp(body, RAMP_KINDS[path.ramps.find(r) % RAMP_KINDS.size()], w, l, h)


## Aparência da rampa: tábuas sobre cavaletes, chapa de ferro com vigas ou calçamento de pedra.
func _dress_ramp(body: Node3D, kind: String, w: float, l: float, h: float) -> void:
	var look := Node3D.new()
	body.add_child(look)
	var deck: StandardMaterial3D = ProcMesh.tex_mat("tabuas.jpg", Color(0.9, 0.74, 0.58), 3.0, 0.85)
	var side: StandardMaterial3D = ProcMesh.tex_mat("n_madeira.jpg", Color(0.5, 0.34, 0.2), 3.0, 0.9)
	if kind == "ferro":
		deck = ProcMesh.tex_mat("chapa.jpg", Color(0.8, 0.82, 0.86), 2.0, 0.5, 0.45)
		side = ProcMesh.tex_mat("n_metal.jpg", Color(0.62, 0.3, 0.16), 3.0, 0.8, 0.2)
	elif kind == "pedra":
		deck = ProcMesh.tex_mat("paralelepipedo.jpg", Color(1.0, 0.97, 0.92), 3.0, 0.95)
		side = ProcMesh.tex_mat("pedra.jpg", Color.WHITE, 3.0, 0.95)
	var y: float = 0.07
	var n: Vector3 = Vector3(0, l, h).normalized()
	var top := SurfaceTool.new()
	var wall := SurfaceTool.new()
	var paint := SurfaceTool.new()
	for st: SurfaceTool in [top, wall, paint]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(top, Vector3(-w, y, 0), Vector3(w, y, 0), Vector3(w, h + y, -l), Vector3(-w, h + y, -l), n)
	_quad(wall, Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(w, h + y, -l), Vector3(-w, h + y, -l), Vector3(0, 0, -1))
	for sx: float in [-1.0, 1.0]:
		_tri(wall, Vector3(w * sx, 0, 0), Vector3(w * sx, 0, -l), Vector3(w * sx, h + y, -l), Vector3(sx, 0, 0))
	# setas pintadas e faixa na ponta: dá para ver a rampa de longe
	for i in 2:
		var t: float = 0.22 + 0.3 * float(i)
		for sx: float in [-1.0, 1.0]:
			var pts: Array[Vector3] = []
			for q: Vector2 in [Vector2(sx * 3.2, t), Vector2(0, t + 0.16), Vector2(0, t + 0.28), Vector2(sx * 3.2, t + 0.12)]:
				pts.append(Vector3(q.x, h * q.y + y + 0.03, -l * q.y))
			_quad(paint, pts[0], pts[1], pts[2], pts[3], n)
	_quad(paint, Vector3(-w, h * 0.93 + y + 0.03, -l * 0.93), Vector3(w, h * 0.93 + y + 0.03, -l * 0.93),
		Vector3(w, h + y + 0.03, -l), Vector3(-w, h + y + 0.03, -l), n)
	_surface(look, top, _two_sided(deck))
	_surface(look, wall, _two_sided(side))
	_surface(look, paint, _two_sided(ProcMesh.tex_mat("n_metal.jpg", Color(1.0, 0.78, 0.12), 2.5, 0.7)))
	var frame := Node3D.new()
	body.add_child(frame)
	for sx: float in [-1.0, 1.0]:
		if kind == "pedra":
			for i in 5:
				var t: float = 0.15 + 0.2 * float(i)
				Nature._rock(frame, Vector3(sx * (w + 0.35), h * t * 0.7 - 0.1, -l * t), 0.55 + 0.45 * t, rock_tint, i)
		else:
			var beam: Vector3 = Vector3(0.28, 0.3, sqrt(l * l + h * h))
			ProcMesh.box(frame, beam, Vector3(sx * (w + 0.1), h * 0.5 + 0.1, -l * 0.5), Color.WHITE, Vector3(rad_to_deg(atan(h / l)), 0, 0)).material_override = side
			for i in 3:
				var t: float = 0.4 + 0.28 * float(i)
				ProcMesh.box(frame, Vector3(0.3, h * t + 0.25, 0.3), Vector3(sx * (w + 0.12), (h * t + 0.25) * 0.5, -l * t), Color.WHITE).material_override = side
	ProcMesh.merge_meshes(frame)


# ---------- tobogã

func _slide_basis(along: float) -> Transform3D:
	var d: float = path.slide + along
	return Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP), path.point_at(d) + Vector3(0, TrackPath.slide_height(along), 0))


## Tobogã: subida de tábuas, descida lisa e colorida. As laterais são muros (camada 2), do chão até acima da borda.
func _build_slide() -> void:
	if path.slide < 0.0:
		return
	var body := StaticBody3D.new()
	body.name = "Slide"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var rails := StaticBody3D.new()
	rails.name = "SlideRails"
	rails.collision_layer = 2
	rails.collision_mask = 0
	add_child(rails)
	var w: float = road_half_width + 0.3
	var steps: int = int(TrackPath.SLIDE_LENGTH / 2.0)
	var floor_faces := PackedVector3Array()
	var rail_faces := PackedVector3Array()
	var rows: Array[PackedVector3Array] = [] # por passo: [esquerda, direita]
	for i in steps + 1:
		var xf: Transform3D = _slide_basis(2.0 * float(i))
		rows.append(PackedVector3Array([xf * Vector3(-w, 0, 0), xf * Vector3(w, 0, 0)]))
	for i in steps:
		var a: PackedVector3Array = rows[i]
		var b: PackedVector3Array = rows[i + 1]
		floor_faces.append_array(PackedVector3Array([a[0], b[0], b[1], a[0], b[1], a[1]]))
		for s in 2:
			var ha: float = _rail_height(2.0 * float(i))
			var hb: float = _rail_height(2.0 * float(i + 1))
			var a0 := Vector3(a[s].x, 0, a[s].z)
			var b0 := Vector3(b[s].x, 0, b[s].z)
			var a1: Vector3 = a[s] + Vector3(0, ha, 0)
			var b1: Vector3 = b[s] + Vector3(0, hb, 0)
			rail_faces.append_array(PackedVector3Array([a0, a1, b1, a0, b1, b0]))
	for pair: Array in [[body, floor_faces], [rails, rail_faces]]:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(pair[1] as PackedVector3Array)
		shape.backface_collision = true
		var cs := CollisionShape3D.new()
		cs.shape = shape
		(pair[0] as Node3D).add_child(cs)
	for end: float in [0.0, TrackPath.SLIDE_LENGTH]:
		for sx: float in [-1.0, 1.0]:
			var post: ConvexPolygonShape3D = _post_shape(0.6)
			var pc := CollisionShape3D.new()
			pc.shape = post
			pc.position = _slide_basis(end) * Vector3(sx * (w + 0.15), 2.0, 0)
			rails.add_child(pc)
	if not NetworkManager.is_headless():
		_dress_slide(body, rows, steps)


## Altura da borda. As pontas têm um poste redondo: quem bate de quina escorrega para um dos lados.
func _rail_height(_along: float) -> float:
	return 1.1 # mureta inteira desde o começo: ponta baixa fazia o kart encalhar


func _dress_slide(body: Node3D, rows: Array[PackedVector3Array], steps: int) -> void:
	var climb := SurfaceTool.new()
	var chute_a := SurfaceTool.new()
	var chute_b := SurfaceTool.new()
	var skirt := SurfaceTool.new()
	var rim := SurfaceTool.new()
	for st: SurfaceTool in [climb, chute_a, chute_b, skirt, rim]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crest: float = TrackPath.SLIDE_UP + TrackPath.SLIDE_TOP
	var lift := Vector3(0, 0.06, 0)
	for i in steps:
		var u0: float = 2.0 * float(i)
		var u1: float = u0 + 2.0
		var a: PackedVector3Array = rows[i]
		var b: PackedVector3Array = rows[i + 1]
		var n: Vector3 = (b[1] - a[0]).cross(b[0] - a[1]).normalized()
		if n.y < 0.0:
			n = -n
		if u0 < crest - 0.1:
			var w: float = road_half_width
			_quad(climb, a[0] + lift, a[1] + lift, b[1] + lift, b[0] + lift, n, PackedVector2Array([Vector2(-w, u0), Vector2(w, u0), Vector2(w, u1), Vector2(-w, u1)]))
		else: # escorregador: raias de duas cores
			for k in 6:
				var t0: float = float(k) / 6.0
				var t1: float = float(k + 1) / 6.0
				_quad(chute_a if k % 2 == 0 else chute_b, a[0].lerp(a[1], t0) + lift, a[0].lerp(a[1], t1) + lift,
					b[0].lerp(b[1], t1) + lift, b[0].lerp(b[1], t0) + lift, n)
		for s in 2:
			var out: Vector3 = (a[s] - a[1 - s]).normalized()
			var ha := Vector3(0, _rail_height(u0), 0)
			var hb := Vector3(0, _rail_height(u1), 0)
			var a0 := Vector3(a[s].x, -0.1, a[s].z) + out * 0.3
			var b0 := Vector3(b[s].x, -0.1, b[s].z) + out * 0.3
			_quad(skirt, a0, a[s] + out * 0.3, b[s] + out * 0.3, b0, out,
				PackedVector2Array([Vector2(u0, 0), Vector2(u0, -a[s].y), Vector2(u1, -b[s].y), Vector2(u1, 0)]))
			_quad(rim, a[s], a[s] + ha, b[s] + hb, b[s], -out)
			_quad(rim, a[s] + ha, a[s] + ha + out * 0.3, b[s] + hb + out * 0.3, b[s] + hb, Vector3.UP)
			_quad(rim, a[s] + out * 0.3, a[s] + ha + out * 0.3, b[s] + hb + out * 0.3, b[s] + out * 0.3, out)
	_surface(body, climb, _two_sided(ProcMesh.tex_mat("tabuas.jpg", Color(0.9, 0.74, 0.58), 3.0, 0.85)))
	_surface(body, chute_a, _two_sided(ProcMesh.tex_mat("n_metal.jpg", _boost(slide_colors[0]), 6.0, 0.22)))
	_surface(body, chute_b, _two_sided(ProcMesh.tex_mat("n_metal.jpg", _boost(slide_colors[0].lightened(0.45)), 6.0, 0.22)))
	_surface(body, skirt, _two_sided(ProcMesh.tex_mat("n_madeira.jpg", Color(0.62, 0.43, 0.27), 3.0, 0.9)))
	_surface(body, rim, _two_sided(ProcMesh.tex_mat("n_metal.jpg", _boost(slide_colors[1]), 5.0, 0.35)))
	# pilares de tora e portal de entrada
	var frame := Node3D.new()
	body.add_child(frame)
	var log_mat: StandardMaterial3D = ProcMesh.tex_mat("n_madeira.jpg", Color(0.45, 0.3, 0.18), 2.0, 0.95)
	var w2: float = road_half_width + 0.75
	for i in range(4, steps - 4, 4):
		var xf: Transform3D = _slide_basis(2.0 * float(i))
		for sx: float in [-1.0, 1.0]:
			var p: Vector3 = xf * Vector3(sx * w2, 0, 0)
			var h: float = p.y + 0.9
			ProcMesh.cyl(frame, 0.24, h, Vector3(p.x, h * 0.5, p.z), Color.WHITE).material_override = log_mat
	for end: float in [0.0, TrackPath.SLIDE_LENGTH]: # postes listrados nas pontas
		for sx: float in [-1.0, 1.0]:
			var p: Vector3 = _slide_basis(end) * Vector3(sx * (road_half_width + 0.45), 0, 0)
			for k in 4:
				ProcMesh.cyl(frame, 0.6, 0.4, p + Vector3(0, 0.2 + 0.4 * float(k), 0), Color(0.95, 0.75, 0.1) if k % 2 == 0 else Color(0.12, 0.12, 0.14))
			ProcMesh.sphere(frame, 0.6, p + Vector3(0, 1.6, 0), Color(0.95, 0.75, 0.1), Vector3(1, 0.5, 1))
	var gate: Transform3D = _slide_basis(TrackPath.SLIDE_UP + 2.0)
	var arch := Node3D.new()
	arch.transform = gate
	frame.add_child(arch)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.cyl(arch, 0.34, 6.4, Vector3(sx * w2, 3.0, 0), Color.WHITE).material_override = log_mat
	ProcMesh.box(arch, Vector3(w2 * 2.0 + 1.2, 2.8, 0.35), Vector3(0, 6.6, 0), Color.WHITE).material_override = ProcMesh.tex_mat("tabuas.jpg", Color.WHITE, 3.0, 0.85)
	ProcMesh.merge_meshes(frame)
	var sign_text := Label3D.new()
	sign_text.text = "TOBOGÃ"
	sign_text.font_size = 230
	sign_text.pixel_size = 0.012
	sign_text.modulate = Color(1.0, 0.95, 0.5)
	sign_text.outline_modulate = Color(0.25, 0.1, 0.02)
	sign_text.outline_size = 40
	sign_text.transform = gate * Transform3D(Basis.IDENTITY, Vector3(0, 6.5, 0.25))
	body.add_child(sign_text)


# ---------- obstáculos

## Colisão redonda e alta (o kart contorna, não sobe em cima). Prisma de 12 lados: o cilindro da física às vezes não avisa a batida.
func _post_shape(radius: float) -> ConvexPolygonShape3D:
	var pts := PackedVector3Array()
	for i in 12:
		var a: float = TAU * (float(i) + 0.5) / 12.0
		for y: float in [-2.5, 2.5]:
			pts.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	return shape


func _build_obstacles() -> void:
	if path.obstacles.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Obstacles"
	body.collision_layer = KartController.OBSTACLE_LAYER # a Pedra Rolante passa por eles
	body.collision_mask = 0
	add_child(body)
	for i in path.obstacles.size():
		var o: Dictionary = path.obstacles[i]
		var pos: Vector3 = path.point_at(float(o["d"])) + path.right_at(float(o["d"])) * float(o["lat"])
		var cs := CollisionShape3D.new()
		cs.shape = _post_shape(float(o["r"]))
		cs.position = pos + Vector3(0, 2.0, 0)
		body.add_child(cs)
		var look: Node3D = null
		if not NetworkManager.is_headless():
			look = Node3D.new()
			body.add_child(look)
			Nature.obstacle(look, obstacle_kinds[int(o["kind"])], pos, rock_tint, i)
			ProcMesh.merge_meshes(look)
		_obstacles.append({"shape": cs, "look": look, "at": pos})


var _obstacles: Array[Dictionary] = []
const OBSTACLE_BACK: float = 9.0 # segundos até o obstáculo quebrado voltar

## Pedra Rolante: o obstáculo se despedaça e volta depois. Devolve false se já estava quebrado.
func break_obstacle(i: int) -> bool:
	if i >= _obstacles.size():
		return false
	var o: Dictionary = _obstacles[i]
	var shape: CollisionShape3D = o["shape"] as CollisionShape3D
	if shape.disabled:
		return false
	shape.disabled = true
	var look: Node3D = o["look"] as Node3D
	if look != null:
		look.visible = false
		var at: Vector3 = o["at"]
		ItemBase.burst(look, at + Vector3.UP, rock_tint, 34, 13.0)
		ItemBase.burst(look, at + Vector3.UP, Color(0.5, 0.36, 0.22), 20, 9.0)
	get_tree().create_timer(OBSTACLE_BACK, false, true).timeout.connect(_mend_obstacle.bind(i))
	return true


func _mend_obstacle(i: int) -> void:
	var o: Dictionary = _obstacles[i]
	for node in get_tree().get_nodes_in_group("karts"): # ninguém pode ficar preso dentro
		if (node as Node3D).global_position.distance_to(o["at"] as Vector3) < 7.0:
			get_tree().create_timer(1.0, false, true).timeout.connect(_mend_obstacle.bind(i))
			return
	(o["shape"] as CollisionShape3D).disabled = false
	if o["look"] != null:
		(o["look"] as Node3D).visible = true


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
			box.global_position = path.point_at(d) + path.right_at(d) * lane + Vector3(0, path.surface_y(d), 0)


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
