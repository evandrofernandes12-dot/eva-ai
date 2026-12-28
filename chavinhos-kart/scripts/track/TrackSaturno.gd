class_name TrackSaturno
extends TrackBase
## Anéis de Saturno: base espacial numa lua de pedra, com asteroides voando e pouca gravidade (pulos bem compridos).

const CYAN: Color = Color(0.25, 0.9, 1.0)
const VIOLET: Color = Color(0.72, 0.4, 1.0)
const AMBER: Color = Color(1.0, 0.72, 0.25)
const ROCK: Color = Color(0.6, 0.58, 0.68)

var _belts: Array[Node3D] = []
var _dish: Node3D


func _init_theme() -> void:
	track_title = "ANÉIS DE SATURNO"
	gravity = 0.6
	offroad_factor = 0.6
	ground_color = Color(0.36, 0.35, 0.42)
	ground_tex = "pedra.jpg"
	ground_meters = 11.0
	ground_tint = Color(0.62, 0.6, 0.76)
	road_tex = "chapa.jpg"
	road_meters = 5.0
	road_tint = Color(0.5, 0.56, 0.72)
	wall_tex = "n_metal.jpg"
	wall_colors = [Color(0.74, 0.77, 0.84), Color(0.34, 0.38, 0.54)]
	wall_height = 1.8
	curb_colors = [CYAN, VIOLET]
	curb_glow = 0.8
	line_color = AMBER
	gate_color = Color(0.3, 0.34, 0.5)
	stone_density = 0.8
	rock_tint = Color(0.78, 0.76, 0.95)
	obstacle_kinds = ["pedra", "barris", "pedra"]
	slide_colors = [Color(0.45, 0.3, 0.95), Color(0.85, 0.88, 0.95)]
	green_is_leaf = false
	sky_top = Color(0.008, 0.008, 0.03)
	sky_horizon = Color(0.05, 0.045, 0.12)
	sun_color = Color(1.0, 0.95, 0.86)
	sun_energy = 1.15
	ambient_color = Color(0.56, 0.58, 0.82)
	ambient_energy = 0.55
	dust_color = Color(0.7, 0.68, 0.78, 0.7)
	fog_density = 0.0006


func _make_centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n: int = 240
	for i in n:
		var t: float = TAU * float(i) / float(n)
		var r: float = 136.0 + 24.0 * cos(2.0 * t + 0.4) + 26.0 * sin(3.0 * t + 1.0)
		pts.append(Vector3(r * cos(t), 0.0, r * sin(t)))
	return pts


func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	FendaScenery.stars(root, rng, 420, 0.03)
	var rings: Array[Color] = [Color(0.72, 0.62, 0.46), Color(0.9, 0.8, 0.6), Color(0.62, 0.52, 0.4), Color(0.82, 0.74, 0.62)]
	FendaScenery.planet(root, Vector3(-250, 170, -390), 92.0, Color(0.93, 0.78, 0.5), rings, Vector3(20, 0, 16))
	FendaScenery.planet(root, Vector3(380, 120, 260), 20.0, Color(0.35, 0.6, 0.95), [], Vector3.ZERO)
	FendaScenery.planet(root, Vector3(120, 260, 430), 14.0, Color(0.8, 0.45, 0.36), [], Vector3.ZERO)
	_build_base(root)
	var d: float = 8.0
	var idx: int = 0
	while d < path.length:
		var to_road: Vector3 = -path.right_at(d) * outside_side(d)
		var inner: Vector3 = path.point_at(d) + to_road * (wall_offset + 4.0)
		match idx % 5:
			0:
				_dome(root, outside_point(d, 12.0), rng.randf_range(5.0, 7.5), [CYAN, VIOLET, AMBER][(idx / 5) % 3])
				_beacon(root, inner - to_road * 2.0, CYAN)
			1:
				_crater(root, outside_point(d, 11.0), rng.randf_range(5.0, 8.0))
				_crystals(root, inner, rng, VIOLET)
			2:
				_antenna(root, outside_point(d, 5.0), to_road)
				_crater(root, inner + to_road * 5.0, rng.randf_range(4.0, 6.0))
			3:
				_tank(root, outside_point(d, 5.0), to_road)
				_beacon(root, inner - to_road * 2.0, AMBER)
			4:
				_crystals(root, outside_point(d, 4.0), rng, CYAN)
				Nature._rock(root, outside_point(d + 6.0, 9.0), rng.randf_range(3.0, 5.5), rock_tint, idx)
		idx += 1
		d += rng.randf_range(15.0, 21.0)
	for k in 4: # aros de neon por cima da pista
		var at: float = path.length * (0.12 + 0.25 * float(k))
		var hoop: Node3D = FendaScenery.facing(root, path.point_at(at) + Vector3(0, 1.0, 0), path.tangent_at(at))
		for z: float in [0.0, 3.0]:
			var c: Color = CYAN if k % 2 == 0 else VIOLET
			ProcMesh.torus(hoop, 16.7, 17.2, Vector3(0, 0, z), c, Vector3(90, 0, 0)).material_override = ProcMesh.mat(c, 0.3, 0.0, 1.8)
	# três cinturões de asteroides girando
	for b in 3:
		var belt := Node3D.new()
		add_child(belt)
		for i in 9:
			var a: float = TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 9.0
			var r: float = 95.0 + 75.0 * float(b) + rng.randf_range(-14.0, 14.0)
			Nature._rock(belt, Vector3(cos(a) * r, 34.0 + 15.0 * float(b) + rng.randf_range(-6.0, 6.0), sin(a) * r), rng.randf_range(1.6, 5.0), rock_tint, i)
		ProcMesh.merge_meshes(belt)
		_belts.append(belt)


func _process(delta: float) -> void:
	for i in _belts.size():
		_belts[i].rotation.y += delta * [0.035, -0.022, 0.015][i]
	if _dish != null:
		_dish.rotation.y += delta * 0.4


## Base no meio da pista: cúpula de vidro, foguete na plataforma e antena gigante.
func _build_base(root: Node3D) -> void:
	var white := Color(0.86, 0.88, 0.93)
	ProcMesh.cyl(root, 26.0, 1.6, Vector3(0, 0.7, 0), Color(0.42, 0.45, 0.54), Vector3.ZERO, 24.0, 0.7, 0.3)
	ProcMesh.sphere(root, 20.0, Vector3(0, 1.5, 0), Color(0.55, 0.85, 1.0, 0.22), Vector3(1, 0.85, 1), 0.05)
	for i in 6: # arcos da cúpula
		var arc := Node3D.new()
		arc.position = Vector3(0, 1.5, 0)
		arc.rotation.y = PI * float(i) / 6.0
		root.add_child(arc)
		ProcMesh.torus(arc, 19.9, 20.5, Vector3.ZERO, white, Vector3(90, 0, 0), 0.4).scale = Vector3(1, 1, 0.85)
	for i in 7: # prédios dentro da cúpula
		var a: float = TAU * float(i) / 7.0
		var h: float = 5.0 + 1.6 * float((i * 3) % 4)
		ProcMesh.cyl(root, 2.1, h, Vector3(cos(a) * 10.0, 1.5 + h * 0.5, sin(a) * 10.0), white, Vector3.ZERO, 1.8, 0.6)
		ProcMesh.torus(root, 1.8, 2.25, Vector3(cos(a) * 10.0, 1.5 + h * 0.65, sin(a) * 10.0), AMBER).material_override = ProcMesh.mat([AMBER, CYAN][i % 2], 0.3, 0.0, 1.8)
	# foguete
	var r := Vector3(52, 0, -26)
	ProcMesh.cyl(root, 10.0, 1.2, r + Vector3(0, 0.6, 0), Color(0.42, 0.45, 0.54), Vector3.ZERO, 9.0, 0.7, 0.3)
	ProcMesh.cyl(root, 4.0, 24.0, r + Vector3(0, 17.0, 0), white, Vector3.ZERO, 3.6, 0.6)
	ProcMesh.cyl(root, 3.6, 9.0, r + Vector3(0, 33.5, 0), Color(0.88, 0.3, 0.16), Vector3.ZERO, 0.3, 0.5)
	ProcMesh.cyl(root, 3.2, 4.0, r + Vector3(0, 3.5, 0), Color(0.3, 0.3, 0.34), Vector3.ZERO, 2.0, 0.7, 0.3)
	for i in 4:
		var a: float = TAU * float(i) / 4.0
		ProcMesh.box(root, Vector3(4.5, 7.0, 0.5), r + Vector3(cos(a) * 5.0, 6.0, sin(a) * 5.0), Color(0.88, 0.3, 0.16), Vector3(0, -rad_to_deg(a), 14), 0.5)
		ProcMesh.sphere(root, 1.0, r + Vector3(cos(a) * 3.3, 21.0, sin(a) * 3.3), CYAN, Vector3.ONE, 0.2, 1.4)
	# antena que gira
	var p := Vector3(-50, 0, 30)
	ProcMesh.cyl(root, 5.0, 14.0, p + Vector3(0, 7.0, 0), white, Vector3.ZERO, 2.0, 0.7)
	_dish = Node3D.new()
	_dish.position = p + Vector3(0, 17.0, 0)
	add_child(_dish)
	var tilt := Node3D.new()
	tilt.rotation_degrees = Vector3(-52, 0, 0)
	_dish.add_child(tilt)
	ProcMesh.cyl(tilt, 1.5, 3.5, Vector3(0, 2.0, 0), white, Vector3.ZERO, 11.0, 0.6)
	KartVisuals._limb(tilt, Vector3(0, 3.0, 0), Vector3(0, 11.0, 0), 0.3, white)
	ProcMesh.sphere(tilt, 0.9, Vector3(0, 11.5, 0), Color(1.0, 0.3, 0.25), Vector3.ONE, 0.2, 2.5)
	ProcMesh.merge_meshes(_dish)


func _dome(root: Node3D, pos: Vector3, r: float, glow: Color) -> void:
	ProcMesh.cyl(root, r * 1.08, 1.2, pos + Vector3(0, 0.5, 0), Color(0.7, 0.72, 0.8), Vector3.ZERO, r, 0.6, 0.3)
	ProcMesh.sphere(root, r * 0.96, pos + Vector3(0, 1.0, 0), Color(0.5, 0.52, 0.62), Vector3(1, 0.8, 1), 0.6)
	ProcMesh.torus(root, r * 0.8, r * 0.86, pos + Vector3(0, 1.0 + r * 0.42, 0), glow).material_override = ProcMesh.mat(glow, 0.3, 0.0, 1.6)
	for i in 6:
		var a: float = TAU * float(i) / 6.0
		ProcMesh.sphere(root, r * 0.13, pos + Vector3(cos(a) * r * 0.9, 1.0 + r * 0.2, sin(a) * r * 0.9), AMBER, Vector3.ONE, 0.2, 1.4)


func _crater(root: Node3D, pos: Vector3, r: float) -> void:
	var rock: StandardMaterial3D = ProcMesh.tex_mat("pedra.jpg", Color(0.62, 0.6, 0.76), 7.0, 1.0)
	var rim: MeshInstance3D = ProcMesh.torus(root, r * 0.62, r, pos, ROCK)
	rim.scale = Vector3(1, 0.45, 1)
	rim.material_override = rock
	ProcMesh.cyl(root, r * 0.72, 0.1, pos + Vector3(0, 0.05, 0), Color(0.17, 0.16, 0.22), Vector3.ZERO, -1.0, 0.95)


func _crystals(root: Node3D, pos: Vector3, rng: RandomNumberGenerator, c: Color) -> void:
	for i in 5:
		ProcMesh.cyl(root, 0.6, rng.randf_range(2.5, 5.0), pos + Vector3(rng.randf_range(-1.8, 1.8), 1.4, rng.randf_range(-1.8, 1.8)), c,
			Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(-24, 24)), 0.0, 0.1, 0.0, 0.9)


func _beacon(root: Node3D, pos: Vector3, c: Color) -> void:
	ProcMesh.cyl(root, 0.16, 4.6, pos + Vector3(0, 2.3, 0), Color(0.6, 0.63, 0.7), Vector3.ZERO, -1.0, 0.6, 0.3)
	ProcMesh.sphere(root, 0.42, pos + Vector3(0, 4.8, 0), c, Vector3.ONE, 0.2, 2.5)


func _antenna(root: Node3D, pos: Vector3, to_road: Vector3) -> void:
	var n: Node3D = FendaScenery.facing(root, pos, to_road)
	var white := Color(0.86, 0.88, 0.93)
	ProcMesh.cyl(n, 0.5, 5.0, Vector3(0, 2.5, 0), white, Vector3.ZERO, 0.3, 0.6)
	ProcMesh.cyl(n, 0.4, 1.0, Vector3(0, 5.6, -0.4), white, Vector3(-55, 0, 0), 2.6, 0.6)
	ProcMesh.sphere(n, 0.28, Vector3(0, 6.6, -1.7), Color(1.0, 0.3, 0.25), Vector3.ONE, 0.2, 2.5)


## Tanque de combustível com canos.
func _tank(root: Node3D, pos: Vector3, to_road: Vector3) -> void:
	var n: Node3D = FendaScenery.facing(root, pos, to_road)
	for x: float in [-2.4, 2.4]:
		ProcMesh.cyl(n, 1.7, 5.6, Vector3(x, 2.8, 0), Color(0.8, 0.82, 0.88), Vector3.ZERO, -1.0, 0.6, 0.3)
		ProcMesh.sphere(n, 1.7, Vector3(x, 5.6, 0), Color(0.8, 0.82, 0.88), Vector3(1, 0.5, 1), 0.6)
		ProcMesh.torus(n, 1.6, 1.85, Vector3(x, 3.4, 0), AMBER).material_override = ProcMesh.mat(AMBER if x < 0.0 else CYAN, 0.3, 0.0, 1.4)
	KartVisuals._limb(n, Vector3(-2.4, 4.8, -1.2), Vector3(2.4, 4.8, -1.2), 0.22, Color(0.45, 0.48, 0.56))
