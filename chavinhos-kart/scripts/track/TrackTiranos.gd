class_name TrackTiranos
extends TrackBase
## Vale dos Tiranos: selva dos dinossauros em volta de um vulcão, com T-Rex vivos e ossadas por cima da pista.

const LAVA: Color = Color(1.0, 0.42, 0.08)

var _walker: Node3D
var _lookers: Array[Node3D] = []
var _smoke: Node3D
var _time: float = 0.0


func _init_theme() -> void:
	track_title = "VALE DOS TIRANOS"
	offroad_factor = 0.55
	ground_color = Color(0.3, 0.36, 0.18)
	ground_tex = "grama.jpg"
	ground_tint = Color(0.78, 0.86, 0.6)
	road_tex = "terra.jpg"
	road_tint = Color(0.92, 0.78, 0.66)
	wall_tex = "pedra.jpg"
	wall_colors = [Color(0.62, 0.58, 0.5), Color(0.5, 0.5, 0.42)]
	wall_height = 2.2
	curb_colors = [Color(0.86, 0.42, 0.12), Color(0.93, 0.89, 0.78)]
	line_color = Color(0.93, 0.89, 0.78)
	gate_color = Color(0.42, 0.28, 0.16)
	sky_photo = "ceu_tarde.jpg"
	sky_sun = Vector2(0.6, 4.0)
	sky_horizon = Color(0.92, 0.62, 0.42)
	sun_color = Color(1.0, 0.8, 0.58)
	sun_energy = 1.35
	fog_density = 0.0016
	grass_density = 2.0
	grass_tint = Color(0.78, 0.95, 0.55)
	leaf_tint = Color(0.75, 0.95, 0.6)
	rock_tint = Color(0.86, 0.8, 0.72)
	tree_count = 70
	obstacle_kinds = ["pedra", "tronco", "pedra"]
	slide_colors = [Color(0.95, 0.45, 0.1), Color(0.36, 0.5, 0.2)]
	dust_color = Color(0.5, 0.4, 0.26, 0.8)


func _make_centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n: int = 240
	for i in n:
		var t: float = TAU * float(i) / float(n)
		var r: float = 134.0 + 22.0 * sin(2.0 * t + 1.2) + 32.0 * cos(3.0 * t + 2.4)
		pts.append(Vector3(r * cos(t), 0.0, r * sin(t)))
	return pts


func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 65
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	_build_volcano(root, rng)
	FendaScenery.ribs(root, path.point_at(path.length * 0.35), path.tangent_at(path.length * 0.35), 16.8, 15.0, 5)
	FendaScenery.ribs(root, path.point_at(path.length * 0.86), path.tangent_at(path.length * 0.86), 16.8, 15.0, 4)
	var d: float = 8.0
	var idx: int = 0
	while d < path.length:
		var to_road: Vector3 = -path.right_at(d) * outside_side(d)
		var inner: Vector3 = path.point_at(d) + to_road * (wall_offset + 3.0)
		match idx % 5:
			0:
				FendaScenery.palm(root, outside_point(d, 4.0), rng.randf_range(8.0, 12.0), rng.randf_range(-1.6, 1.6))
				_nest(root, inner, rng)
			1:
				FendaScenery.skull(root, outside_point(d, 5.0), to_road, rng.randf_range(4.0, 5.5))
				FendaScenery.palm(root, inner + to_road * 2.0, rng.randf_range(6.0, 9.0), rng.randf_range(-1.2, 1.2))
			2:
				_fern(root, inner, rng.randf_range(1.0, 1.7))
				_fern(root, outside_point(d, 2.5), rng.randf_range(1.2, 2.0))
				_totem(root, outside_point(d + 5.0, 3.5), to_road)
			3:
				FendaScenery.palm(root, outside_point(d, 7.0), rng.randf_range(9.0, 14.0), rng.randf_range(-2.0, 2.0))
				FendaScenery.palm(root, outside_point(d + 5.0, 3.5), rng.randf_range(6.0, 9.0), rng.randf_range(-1.5, 1.5))
			4:
				_fern(root, outside_point(d, 3.0), rng.randf_range(1.3, 2.1))
				Nature._rock(root, inner, rng.randf_range(1.5, 2.6), rock_tint, idx)
		idx += 1
		d += rng.randf_range(12.0, 17.0)
	# dois T-Rex espiando por cima do muro
	for k in 2:
		var at: float = path.length * [0.17, 0.62][k]
		var spot: Node3D = FendaScenery.facing(self, outside_point(at, 17.0), -path.right_at(at) * outside_side(at))
		_lookers.append(FendaScenery.live_rex(spot, [Color(0.4, 0.5, 0.24), Color(0.62, 0.36, 0.2)][k], 0.85))
	# e um passeando em volta do vulcão
	_walker = Node3D.new()
	add_child(_walker)
	var body: Node3D = FendaScenery.live_rex(_walker, Color(0.3, 0.48, 0.3), 0.8)
	body.position = Vector3(57.0, 0, 0)


func _process(delta: float) -> void:
	_time += delta
	if _walker != null:
		_walker.rotation.y = _time * 0.09
		var body: Node3D = _walker.get_child(0) as Node3D
		body.position.y = absf(sin(_time * 2.6)) * 0.7
		body.rotation.z = sin(_time * 2.6) * 0.05
	for i in _lookers.size(): # abaixa a cabeça e ruge
		var k: float = maxf(sin(_time * 0.9 + 2.4 * float(i)), 0.0)
		_lookers[i].rotation = Vector3(-0.2 * k, 0.16 * sin(_time * 0.5 + float(i)), 0)
	if _smoke != null:
		_smoke.rotation.y = _time * 0.06
		_smoke.scale = Vector3.ONE * (1.0 + 0.04 * sin(_time * 0.7))


func _build_volcano(root: Node3D, rng: RandomNumberGenerator) -> void:
	var rock: StandardMaterial3D = ProcMesh.tex_mat("pedra.jpg", Color(0.46, 0.37, 0.33), 13.0, 1.0)
	var glow: StandardMaterial3D = ProcMesh.mat(LAVA, 0.4, 0.0, 1.8)
	ProcMesh.cyl(root, 47.0, 0.14, Vector3(0, 0.03, 0), LAVA).material_override = glow # lago de lava em volta
	ProcMesh.cyl(root, 41.0, 26.0, Vector3(0, 12.0, 0), Color.WHITE, Vector3.ZERO, 25.0).material_override = rock
	ProcMesh.cyl(root, 25.0, 34.0, Vector3(0, 42.0, 0), Color.WHITE, Vector3.ZERO, 11.0).material_override = rock
	ProcMesh.cyl(root, 9.5, 0.4, Vector3(0, 59.1, 0), LAVA).material_override = glow
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		Nature._rock(root, Vector3(cos(a) * 41.0, -1.0, sin(a) * 41.0), rng.randf_range(4.0, 8.0), Color(0.5, 0.42, 0.38), i)
		if i % 2 == 0:
			Nature._rock(root, Vector3(cos(a + 0.3) * 26.0, 21.0, sin(a + 0.3) * 26.0), rng.randf_range(4.0, 6.5), Color(0.46, 0.37, 0.33), i + 3)
			Nature._rock(root, Vector3(cos(a) * 10.5, 56.5, sin(a) * 10.5), rng.randf_range(2.5, 4.0), Color(0.4, 0.32, 0.3), i + 5)
	for i in 6: # rios de lava descendo
		var a: float = TAU * float(i) / 6.0 + 0.2
		var p: Array[Vector3] = [Vector3(cos(a) * 10.5, 59.0, sin(a) * 10.5), Vector3(cos(a + 0.08) * 24.6, 25.6, sin(a + 0.08) * 24.6), Vector3(cos(a - 0.05) * 42.0, 0.0, sin(a - 0.05) * 42.0)]
		for k in 2:
			KartVisuals._limb(root, p[k], p[k + 1], 1.3 + 0.7 * float(k), LAVA).material_override = glow
	_smoke = Node3D.new()
	add_child(_smoke)
	for i in 12:
		var k: float = float(i)
		ProcMesh.sphere(_smoke, 7.0 + 1.6 * k, Vector3(sin(k * 1.9) * (3.0 + k), 66.0 + 8.5 * k, cos(k * 1.3) * (3.0 + k)), Color(0.36, 0.31, 0.32).lightened(0.03 * k), Vector3(1.1, 0.8, 1.1), 1.0)
	ProcMesh.merge_meshes(_smoke)


func _nest(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	ProcMesh.torus(root, 1.1, 2.1, pos + Vector3(0, 0.3, 0), Color(0.5, 0.36, 0.2)).scale = Vector3(1, 1.1, 1)
	for i in 3:
		var a: float = TAU * float(i) / 3.0 + rng.randf()
		ProcMesh.sphere(root, 0.72, pos + Vector3(cos(a) * 0.62, 0.95, sin(a) * 0.62), [Color(0.93, 0.9, 0.8), Color(0.75, 0.88, 0.85), Color(0.95, 0.8, 0.7)][i], Vector3(0.85, 1.25, 0.85), 0.8)


func _fern(root: Node3D, pos: Vector3, s: float) -> void:
	for i in 8:
		var leaf := Node3D.new()
		leaf.position = pos
		leaf.rotation.y = TAU * float(i) / 8.0
		leaf.scale = Vector3.ONE * s
		root.add_child(leaf)
		ProcMesh.box(leaf, Vector3(0.42, 0.05, 1.3), Vector3(0, 0.62, -0.5), Color(0.24, 0.5, 0.18), Vector3(48, 0, 0), 0.9)
		ProcMesh.box(leaf, Vector3(0.32, 0.05, 1.1), Vector3(0, 1.02, -1.35), Color(0.3, 0.6, 0.22), Vector3(-12, 0, 0), 0.9)


## Tocha de osso e pedra.
func _totem(root: Node3D, pos: Vector3, to_road: Vector3) -> void:
	KartVisuals._limb(root, pos, pos + Vector3(0, 4.2, 0), 0.26, FendaScenery.BONE)
	FendaScenery.skull(root, pos + Vector3(0, 3.2, 0) + to_road * 0.5, to_road, 1.5)
	ProcMesh.cyl(root, 0.35, 0.6, pos + Vector3(0, 4.6, 0), Color(0.3, 0.26, 0.24), Vector3.ZERO, 0.65)
	ProcMesh.sphere(root, 0.55, pos + Vector3(0, 5.1, 0), LAVA, Vector3(1, 1.5, 1), 0.2, 2.2)
