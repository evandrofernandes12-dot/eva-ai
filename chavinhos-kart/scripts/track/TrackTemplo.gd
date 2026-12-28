class_name TrackTemplo
extends TrackBase
## Templo do Sol Robô: deserto com pirâmide mecânica, lasers girando, engrenagens e estátuas do Faraó-9.

const GOLD: Color = Color(0.95, 0.72, 0.25)
const BLUE: Color = Color(0.14, 0.3, 0.66)
const CYAN: Color = Color(0.2, 0.95, 1.0)
const RED: Color = Color(1.0, 0.22, 0.12)
const SAND: Color = Color(0.74, 0.57, 0.36)

var _eye: Node3D
var _gears: Array[Node3D] = []
var _rift: Node3D


func _init_theme() -> void:
	track_title = "TEMPLO DO SOL ROBÔ"
	offroad_factor = 0.48
	ground_color = Color(0.78, 0.62, 0.4)
	ground_tex = "areia.jpg"
	ground_tint = Color(0.78, 0.66, 0.5)
	road_tex = "paralelepipedo.jpg"
	road_meters = 5.0
	road_tint = Color(1.0, 0.86, 0.64)
	wall_tex = "pedra.jpg"
	wall_colors = [Color(0.83, 0.67, 0.44), Color(0.68, 0.53, 0.34)]
	wall_height = 2.6
	curb_colors = [BLUE, GOLD]
	line_color = GOLD
	gate_color = BLUE
	sky_photo = "ceu_dia.jpg"
	sky_sun = Vector2(0.6, 48.0)
	sky_horizon = Color(0.92, 0.8, 0.62)
	sun_color = Color(1.0, 0.92, 0.76)
	sun_energy = 1.15
	fog_density = 0.0011
	grass_density = 0.25
	grass_tint = Color(1.0, 0.92, 0.6)
	stone_density = 0.5
	rock_tint = Color(1.0, 0.84, 0.6)
	obstacle_kinds = ["pedra", "caixotes", "pedra"]
	slide_colors = [Color(0.95, 0.7, 0.15), Color(0.14, 0.3, 0.66)]
	dust_color = Color(0.9, 0.75, 0.5, 0.8)


## Quadrado de cantos bem redondos, acompanhando a pirâmide.
func _make_centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n: int = 240
	for i in n:
		var t: float = TAU * float(i) / float(n)
		var r: float = 112.0 / pow(pow(cos(t), 4.0) + pow(sin(t), 4.0), 0.25)
		r += 10.0 * cos(2.0 * t + 3.0) - 6.0 * cos(4.0 * t) # cantos mais fechados: sobra curva para o drift
		pts.append(Vector3(r * cos(t), 0.0, r * sin(t)))
	return pts


func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	_build_pyramid(root)
	for p: Vector3 in [Vector3(-330, 0, -300), Vector3(-230, 0, -390), Vector3(360, 0, 210)]: # pirâmides ao longe
		for k in 7:
			var w: float = 130.0 - 18.0 * float(k)
			ProcMesh.box(root, Vector3(w, 13.0, w), p + Vector3(0, 6.0 + 13.0 * float(k), 0), SAND, Vector3(0, 20, 0), 0.95)
	var d: float = 8.0
	var idx: int = 0
	while d < path.length:
		var to_road: Vector3 = -path.right_at(d) * outside_side(d)
		var inner: Vector3 = path.point_at(d) + to_road * (wall_offset + 3.5)
		match idx % 5:
			0:
				_statue(root, outside_point(d, 7.0), to_road)
				_obelisk(root, inner, 0.7)
			1:
				_column(root, outside_point(d, 4.0), rng.randf_range(6.0, 10.0))
				_column(root, outside_point(d + 6.0, 4.0), rng.randf_range(3.0, 9.0))
				FendaScenery.palm(root, inner, rng.randf_range(6.0, 9.0), rng.randf_range(-1.4, 1.4))
			2:
				_obelisk(root, outside_point(d, 5.0), 1.0)
				_urns(root, inner)
			3:
				FendaScenery.palm(root, outside_point(d, 4.0), rng.randf_range(7.0, 11.0), rng.randf_range(-1.6, 1.6))
				FendaScenery.palm(root, outside_point(d + 5.0, 8.0), rng.randf_range(6.0, 10.0), rng.randf_range(-1.6, 1.6))
				_column(root, inner, rng.randf_range(3.0, 7.0))
			4:
				_gear(outside_point(d, 5.0), to_road, 5.0)
				_urns(root, inner)
		idx += 1
		d += rng.randf_range(13.0, 18.0)
	for at: float in [0.2, 0.7]:
		_laser_gate(root, path.length * at)
	_rift = FendaScenery.rift(self, path.length * 0.46, CYAN, GOLD)


func _process(delta: float) -> void:
	if _eye != null:
		_eye.rotation.y += delta * 0.3
	if _rift != null:
		_rift.rotate_object_local(Vector3.BACK, delta * 0.35)
	for i in _gears.size():
		_gears[i].rotate_object_local(Vector3.BACK, delta * (0.6 if i % 2 == 0 else -0.6))


func _build_pyramid(root: Node3D) -> void:
	var stone: StandardMaterial3D = ProcMesh.tex_mat("pedra.jpg", Color(1.0, 0.82, 0.55), 9.0, 0.95)
	for k in 9:
		var w: float = 92.0 - 9.6 * float(k)
		ProcMesh.box(root, Vector3(w, 6.4, w), Vector3(0, 3.0 + 6.2 * float(k), 0), SAND).material_override = stone
		if k % 2 == 1: # frisos acesos
			ProcMesh.box(root, Vector3(w + 0.4, 0.7, w + 0.4), Vector3(0, 5.6 + 6.2 * float(k), 0), CYAN, Vector3.ZERO, 0.3, 0.0, 1.2)
	for i in 4: # escadaria e porta em cada lado
		var side := Node3D.new()
		side.rotation.y = PI * 0.5 * float(i)
		root.add_child(side)
		ProcMesh.box(side, Vector3(9.0, 1.2, 70.0), Vector3(0, 28.0, -26.0), GOLD, Vector3(-52.5, 0, 0), 0.6, 0.3)
		ProcMesh.box(side, Vector3(15.0, 13.0, 4.0), Vector3(0, 6.0, -46.5), SAND).material_override = stone
		ProcMesh.box(side, Vector3(8.0, 9.5, 0.5), Vector3(0, 4.7, -48.6), Color(0.08, 0.1, 0.16), Vector3.ZERO, 0.4)
		ProcMesh.cyl(side, 2.3, 0.5, Vector3(0, 10.8, -48.7), Color(1.0, 0.55, 0.15), Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.0)
		for sx: float in [-1.0, 1.0]:
			ProcMesh.box(side, Vector3(0.7, 9.5, 0.6), Vector3(sx * 4.4, 4.7, -48.7), CYAN, Vector3.ZERO, 0.3, 0.0, 1.6)
	# olho do sol no topo, com quatro lasers girando bem acima da pista
	_eye = Node3D.new()
	_eye.position = Vector3(0, 62.0, 0)
	add_child(_eye)
	ProcMesh.sphere(_eye, 5.0, Vector3.ZERO, Color(1.0, 0.72, 0.2), Vector3.ONE, 0.2, 2.2)
	ProcMesh.torus(_eye, 6.6, 7.8, Vector3.ZERO, GOLD, Vector3(70, 0, 0), 0.8)
	ProcMesh.torus(_eye, 8.4, 9.2, Vector3.ZERO, BLUE, Vector3(20, 0, 30), 0.4)
	for i in 4:
		var a: float = PI * 0.5 * float(i)
		var dir := Vector3(cos(a), -0.33, sin(a))
		KartVisuals._limb(_eye, dir * 8.0, dir * 135.0, 0.35, RED).material_override = ProcMesh.mat(RED, 0.2, 0.0, 2.5)
	ProcMesh.merge_meshes(_eye)


## Estátua sentada do rei robô, com olhos acesos.
func _statue(root: Node3D, pos: Vector3, to_road: Vector3) -> void:
	var n: Node3D = FendaScenery.facing(root, pos, to_road)
	ProcMesh.box(n, Vector3(6.0, 1.6, 7.0), Vector3(0, 0.8, 0), SAND, Vector3.ZERO, 0.95)
	ProcMesh.box(n, Vector3(4.4, 7.5, 1.6), Vector3(0, 5.2, 2.2), SAND.darkened(0.12), Vector3.ZERO, 0.95)
	ProcMesh.rbox(n, Vector3(3.6, 4.2, 2.2), Vector3(0, 5.8, 0.6), SAND, Vector3.ZERO, 0.95)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.rbox(n, Vector3(1.4, 1.4, 3.6), Vector3(sx * 0.95, 3.7, -1.0), SAND, Vector3.ZERO, 0.95)
		ProcMesh.rbox(n, Vector3(1.3, 3.0, 1.3), Vector3(sx * 0.95, 2.6, -2.4), SAND, Vector3.ZERO, 0.95)
		ProcMesh.rbox(n, Vector3(0.9, 3.4, 1.1), Vector3(sx * 2.1, 5.6, 0.1), SAND, Vector3(-24, 0, 0), 0.95)
		ProcMesh.rbox(n, Vector3(0.9, 2.8, 1.2), Vector3(sx * 1.45, 8.9, 0.4), BLUE, Vector3(0, 0, sx * 8.0), 0.6)
		ProcMesh.sphere(n, 0.26, Vector3(sx * 0.5, 9.6, -0.72), CYAN, Vector3(1.4, 0.8, 0.6), 0.2, 2.5)
	ProcMesh.rbox(n, Vector3(2.1, 2.3, 2.0), Vector3(0, 9.4, 0.3), GOLD, Vector3.ZERO, 0.5, 0.3)
	ProcMesh.rbox(n, Vector3(3.0, 1.0, 2.4), Vector3(0, 10.7, 0.5), BLUE, Vector3.ZERO, 0.6)
	ProcMesh.cyl(n, 0.3, 1.4, Vector3(0, 7.7, -0.7), GOLD, Vector3.ZERO, 0.42, 0.5, 0.3)
	ProcMesh.cyl(n, 0.6, 0.3, Vector3(0, 6.4, -0.6), Color(1.0, 0.55, 0.15), Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.0)


func _obelisk(root: Node3D, pos: Vector3, s: float) -> void:
	ProcMesh.box(root, Vector3(3.0, 1.0, 3.0) * s, pos + Vector3(0, 0.5 * s, 0), SAND.darkened(0.15), Vector3.ZERO, 0.95)
	ProcMesh.box(root, Vector3(1.7, 9.0, 1.7) * s, pos + Vector3(0, 5.4 * s, 0), SAND, Vector3.ZERO, 0.95)
	var tip := PrismMesh.new()
	tip.size = Vector3(1.9, 1.8, 1.9) * s
	ProcMesh._add(root, tip, pos + Vector3(0, 10.8 * s, 0), Vector3.ZERO, ProcMesh.mat(GOLD, 0.35, 0.7))
	for i in 4: # escrita acesa nos quatro lados
		ProcMesh.box(root, Vector3(1.76, 0.24, 0.7) * s, pos + Vector3(0, (2.8 + 1.7 * float(i)) * s, 0), CYAN, Vector3.ZERO, 0.3, 0.0, 1.8)
		ProcMesh.box(root, Vector3(0.5, 0.7, 1.76) * s, pos + Vector3(0, (3.6 + 1.7 * float(i)) * s, 0), CYAN, Vector3.ZERO, 0.3, 0.0, 1.8)


func _column(root: Node3D, pos: Vector3, h: float) -> void:
	ProcMesh.cyl(root, 1.5, 0.8, pos + Vector3(0, 0.4, 0), SAND.darkened(0.15), Vector3.ZERO, -1.0, 0.95)
	ProcMesh.cyl(root, 1.05, h, pos + Vector3(0, h * 0.5, 0), SAND, Vector3.ZERO, 0.95, 0.95)
	for y: float in [0.3, 0.62]:
		ProcMesh.torus(root, 0.95, 1.18, pos + Vector3(0, h * y, 0), BLUE)
	if h > 6.5:
		ProcMesh.cyl(root, 1.0, 1.4, pos + Vector3(0, h + 0.5, 0), GOLD, Vector3.ZERO, 1.8, 0.5, 0.3)
	else: # quebrada
		Nature._rock(root, pos + Vector3(2.2, -0.2, 0.8), 1.1, rock_tint, int(h * 10.0))


func _urns(root: Node3D, pos: Vector3) -> void:
	for i in 3:
		var p: Vector3 = pos + Vector3(1.5 * float(i) - 1.5, 0, 0.7 * float(i % 2))
		var c: Color = [Color(0.75, 0.42, 0.24), BLUE, GOLD][i]
		ProcMesh.sphere(root, 0.7, p + Vector3(0, 0.75, 0), c, Vector3(1, 1.15, 1), 0.7)
		ProcMesh.cyl(root, 0.32, 0.6, p + Vector3(0, 1.7, 0), c, Vector3.ZERO, 0.45)


## Engrenagem de bronze em pé, que gira de verdade.
func _gear(pos: Vector3, to_road: Vector3, r: float) -> void:
	var stand: Node3D = FendaScenery.facing(self, pos + Vector3(0, r * 0.72, 0), to_road)
	var g := Node3D.new()
	stand.add_child(g)
	var bronze: StandardMaterial3D = ProcMesh.tex_mat("n_metal.jpg", Color(0.86, 0.56, 0.24), 4.0, 0.55, 0.5)
	ProcMesh.torus(g, r * 0.66, r * 0.95, Vector3.ZERO, GOLD, Vector3(90, 0, 0)).material_override = bronze
	ProcMesh.cyl(g, r * 0.24, 1.6, Vector3.ZERO, GOLD, Vector3(90, 0, 0)).material_override = bronze
	ProcMesh.cyl(g, r * 0.13, 1.8, Vector3.ZERO, CYAN, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 1.8)
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		ProcMesh.box(g, Vector3(r * 0.2, r * 0.24, 1.2), Vector3(cos(a), sin(a), 0) * r, GOLD, Vector3(0, 0, rad_to_deg(a) + 90.0)).material_override = bronze
		if i % 3 == 0:
			ProcMesh.box(g, Vector3(r * 0.16, r * 0.8, 0.7), Vector3(cos(a), sin(a), 0) * r * 0.42, GOLD, Vector3(0, 0, rad_to_deg(a) + 90.0)).material_override = bronze
	ProcMesh.merge_meshes(g)
	_gears.append(g)


## Dois pilares com feixes de laser cruzando por cima da pista (só enfeite: o kart passa por baixo).
func _laser_gate(root: Node3D, d: float) -> void:
	var n: Node3D = FendaScenery.facing(root, path.point_at(d), path.tangent_at(d))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.box(n, Vector3(2.4, 13.0, 2.4), Vector3(sx * 17.4, 6.5, 0), SAND, Vector3.ZERO, 0.95)
		ProcMesh.box(n, Vector3(3.0, 1.2, 3.0), Vector3(sx * 17.4, 13.4, 0), GOLD, Vector3.ZERO, 0.5, 0.3)
		for i in 3:
			ProcMesh.sphere(n, 0.55, Vector3(sx * 16.1, 9.0 + 1.6 * float(i), 0), RED, Vector3.ONE, 0.2, 2.5)
	for i in 3:
		var y: float = 9.0 + 1.6 * float(i)
		KartVisuals._limb(n, Vector3(-16.0, y, 0), Vector3(16.0, 9.0 + 1.6 * float((i + 1) % 3), 0), 0.13, RED).material_override = ProcMesh.mat(RED, 0.2, 0.0, 2.5)
