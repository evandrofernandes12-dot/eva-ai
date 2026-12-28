class_name TrackFiorde
extends TrackBase
## Fiorde de Neon: aldeia viking na neve, runas acesas, aurora boreal, barcos voadores
## e um T-Rex congelado que veio pela fenda do tempo.

const CYAN: Color = Color(0.2, 0.95, 1.0)
const PINK: Color = Color(1.0, 0.3, 0.85)
const LIME: Color = Color(0.4, 1.0, 0.55)
const SNOW: Color = Color(0.9, 0.95, 1.0)
const WOOD: Color = Color(0.36, 0.22, 0.14)

var _ships: Array[Node3D] = []
var _rift: Node3D
var _time: float = 0.0


func _init_theme() -> void:
	track_title = "FIORDE DE NEON"
	offroad_factor = 0.55
	ground_color = Color(0.72, 0.8, 0.92)
	road_color = Color(0.17, 0.19, 0.28)
	wall_colors = [Color(0.82, 0.9, 1.0), Color(0.5, 0.68, 0.88)]
	curb_colors = [CYAN, Color(0.95, 0.97, 1.0)]
	curb_glow = 0.7
	line_color = PINK
	wall_tex = "n_pedra.jpg"
	ground_tex = "neve.jpg"
	road_tint = Color(0.7, 0.76, 1.0)
	grass_density = 0.0
	stone_density = 0.5
	rock_tint = Color(0.85, 0.95, 1.2)
	green_is_leaf = false
	obstacle_kinds = ["pedra", "gelo", "tronco"]
	slide_colors = [Color(0.45, 0.82, 1.0), Color(0.9, 0.96, 1.0)]
	gate_color = Color(0.4, 0.24, 0.15)
	wall_height = 2.0
	sky_top = Color(0.03, 0.04, 0.16)
	sky_horizon = Color(0.2, 0.36, 0.58)
	sun_color = Color(0.72, 0.84, 1.0)
	sun_energy = 0.65
	ambient_color = Color(0.56, 0.62, 0.86)
	ambient_energy = 0.6
	dust_color = Color(0.95, 0.97, 1.0, 0.8)
	fog_density = 0.0014


func _make_centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n: int = 240
	for i in n:
		var t: float = TAU * float(i) / float(n)
		var r: float = 120.0 + 18.0 * cos(2.0 * t + 0.3) + 16.0 * sin(4.0 * t + 1.0)
		pts.append(Vector3(r * cos(t), 0.0, r * sin(t)))
	return pts


func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 793
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	_build_sky(root, rng)
	_build_lake(root)
	var d: float = 6.0
	var idx: int = 0
	while d < path.length:
		var side: float = outside_side(d)
		var to_road: Vector3 = -path.right_at(d) * side
		var inner: Vector3 = path.point_at(d) + to_road * (wall_offset + 2.5)
		match idx % 4:
			0:
				_longhouse(root, outside_point(d, 9.0), to_road, [CYAN, PINK, LIME][(idx / 4) % 3])
				_runestone(root, inner, -to_road, CYAN, rng)
			1:
				_tree(root, outside_point(d, 4.5), rng.randf_range(0.9, 1.4))
				_tree(root, outside_point(d + 7.0, 9.0), rng.randf_range(1.1, 1.7))
				_tree(root, inner + to_road * 2.0, rng.randf_range(0.8, 1.1))
			2:
				_runestone(root, outside_point(d, 3.0), to_road, PINK if idx % 8 == 2 else LIME, rng)
				_crystals(root, inner, rng)
			3:
				_tree(root, outside_point(d, 5.0), rng.randf_range(1.0, 1.6))
				_brazier(root, inner, idx % 8 == 3)
		idx += 1
		d += rng.randf_range(13.0, 19.0)
	_build_rift()
	for i in 3:
		_ship(i)


func _process(delta: float) -> void:
	_time += delta
	for i in _ships.size(): # barcos dando a volta no céu
		var a: float = _time * (0.07 + 0.015 * float(i)) + TAU * float(i) / 3.0
		var r: float = 78.0 + 22.0 * float(i)
		_ships[i].position = Vector3(cos(a) * r, 24.0 + 6.0 * float(i) + sin(_time * 0.8 + float(i)) * 1.5, sin(a) * r)
		_ships[i].rotation = Vector3(sin(_time * 0.7) * 0.05, PI - a, sin(_time * 0.9 + float(i)) * 0.08)
	if _rift != null:
		_rift.rotate_object_local(Vector3.BACK, delta * 0.35)


# ---------- céu

func _sky_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _build_sky(root: Node3D, rng: RandomNumberGenerator) -> void:
	var star: StandardMaterial3D = _sky_mat(Color(0.95, 0.97, 1.0))
	for i in 220:
		var a: float = rng.randf() * TAU
		var up: float = rng.randf_range(0.22, 1.35)
		var s: float = rng.randf_range(0.9, 2.4)
		var pos := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)) * 540.0
		ProcMesh.box(root, Vector3.ONE, pos, Color.WHITE, Vector3(45, 45, 0)).scale = Vector3.ONE * s
		(root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override = star
	# planeta com anel, bem grande no horizonte
	var planet := Vector3(-260, 190, -390)
	ProcMesh.sphere(root, 52.0, planet, Color.WHITE).material_override = _sky_mat(Color(0.85, 0.5, 0.75))
	ProcMesh.sphere(root, 52.6, planet, Color.WHITE, Vector3(1.0, 0.28, 1.0)).material_override = _sky_mat(Color(0.95, 0.68, 0.7))
	var ring: MeshInstance3D = ProcMesh.torus(root, 68.0, 92.0, planet, Color.WHITE, Vector3(22, 0, 18))
	ring.material_override = _sky_mat(Color(0.75, 0.85, 1.0, 0.75))
	ring.scale = Vector3(1.0, 0.03, 1.0)
	ProcMesh.sphere(root, 15.0, Vector3(300, 250, -300), Color.WHITE).material_override = _sky_mat(Color(0.93, 0.95, 1.0))
	# aurora: cortinas onduladas, mais fracas para cima
	for c in 3:
		var col: Color = [Color(0.25, 1.0, 0.6), Color(0.2, 0.8, 1.0), Color(0.85, 0.35, 1.0)][c]
		var start: float = TAU * float(c) / 3.0 + 0.4
		for band in 4:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var y0: float = 95.0 + 25.0 * float(c) + 26.0 * float(band)
			for i in 40:
				var p: Array[Vector3] = []
				for k in 2:
					var t: float = float(i + k) / 40.0
					var ang: float = start + t * 2.3
					var r: float = 430.0 + sin(t * 17.0 + float(c)) * 26.0
					p.append(Vector3(cos(ang) * r, y0 + sin(t * 9.0 + float(c) * 2.0) * 14.0, sin(ang) * r))
				# as pontas da cortina afinam até sumir
				var h0: float = sqrt(sin(PI * float(i) / 40.0))
				var h1: float = sqrt(maxf(sin(PI * float(i + 1) / 40.0), 0.0))
				var drop: float = 26.0 * float(band)
				p[0].y += drop * (h0 - 1.0)
				p[1].y += drop * (h1 - 1.0)
				_quad(st, p[0], p[1], p[1] + Vector3(0, 26.0 * h1, 0), p[0] + Vector3(0, 26.0 * h0, 0), Vector3.BACK)
			_surface(root, st, _sky_mat(Color(col.r, col.g, col.b, [0.42, 0.28, 0.16, 0.07][band])))
	# montanhas nevadas em volta
	for i in 18:
		var a: float = TAU * float(i) / 18.0 + rng.randf_range(-0.1, 0.1)
		var r: float = rng.randf_range(60.0, 95.0)
		var h: float = rng.randf_range(60.0, 115.0)
		var pos := Vector3(cos(a), 0, sin(a)) * rng.randf_range(320.0, 380.0)
		ProcMesh.cyl(root, r, h, pos + Vector3(0, h * 0.5 - 1.0, 0), Color(0.27, 0.34, 0.52), Vector3.ZERO, 0.0, 1.0)
		ProcMesh.cyl(root, r * 0.47, h * 0.45, pos + Vector3(0, h * 0.785, 0), SNOW, Vector3.ZERO, 0.0, 1.0)


# ---------- meio da pista: lago congelado e o T-Rex no gelo

func _build_lake(root: Node3D) -> void:
	ProcMesh.cyl(root, 54.0, 0.1, Vector3(0, 0.02, 0), Color(0.35, 0.7, 0.88), Vector3.ZERO, -1.0, 0.15)
	ProcMesh.cyl(root, 26.0, 0.1, Vector3(0, 0.06, 0), Color(0.25, 0.85, 1.0), Vector3.ZERO, -1.0, 0.15, 0.0, 0.5)
	var rex := Node3D.new()
	rex.rotation.y = 0.6
	root.add_child(rex)
	var green: Color = Color(0.3, 0.52, 0.3)
	ProcMesh.sphere(rex, 5.0, Vector3(0, 11.0, 0), green, Vector3(0.85, 1.0, 1.45))
	KartVisuals._limb(rex, Vector3(0, 13.5, -4.5), Vector3(0, 19.0, -7.0), 2.5, green)
	ProcMesh.sphere(rex, 3.2, Vector3(0, 20.5, -7.6), green, Vector3(0.9, 0.95, 1.1))
	ProcMesh.rbox(rex, Vector3(4.4, 2.6, 6.0), Vector3(0, 20.4, -11.6), green)
	ProcMesh.rbox(rex, Vector3(3.8, 1.2, 5.2), Vector3(0, 17.6, -10.8), green.darkened(0.2), Vector3(18, 0, 0))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(rex, 0.7, Vector3(sx * 2.5, 21.8, -8.8), Color(1.0, 0.8, 0.2), Vector3.ONE, 0.2, 2.5)
		for i in 5:
			ProcMesh.cyl(rex, 0.32, 1.1, Vector3(sx * 1.8, 18.7, -14.0 + 1.1 * float(i)), Color(1, 1, 0.92), Vector3(180, 0, 0), 0.0)
		KartVisuals._limb(rex, Vector3(sx * 3.0, 9.5, 1.0), Vector3(sx * 3.8, 5.5, -1.6), 2.2, green)
		KartVisuals._limb(rex, Vector3(sx * 3.8, 5.5, -1.6), Vector3(sx * 3.8, 1.5, 0.6), 1.2, green)
		ProcMesh.rbox(rex, Vector3(2.8, 1.4, 4.4), Vector3(sx * 3.8, 0.8, -0.8), green.darkened(0.2))
		KartVisuals._limb(rex, Vector3(sx * 2.8, 13.0, -6.0), Vector3(sx * 2.5, 11.4, -8.4), 0.55, green)
	KartVisuals._limb(rex, Vector3(0, 11.0, 5.5), Vector3(0, 9.5, 12.0), 2.4, green)
	KartVisuals._limb(rex, Vector3(0, 9.5, 12.0), Vector3(0, 10.5, 18.0), 1.3, green)
	# bloco de gelo em volta e lascas na base
	ProcMesh.rbox(rex, Vector3(17.0, 26.0, 37.0), Vector3(0, 12.6, 1.8), Color(0.55, 0.88, 1.0, 0.3), Vector3.ZERO, 0.05, 0.0, 0.0, 2.5)
	for i in 14:
		var a: float = TAU * float(i) / 14.0
		ProcMesh.cyl(rex, 2.2, 7.0 + 3.0 * float(i % 3), Vector3(cos(a) * 11.0, 3.0, sin(a) * 21.0 + 1.8), Color(0.6, 0.9, 1.0), Vector3(sin(a) * 18.0, 0, -cos(a) * 18.0), 0.0, 0.1)


# ---------- aldeia

func _facing(root: Node3D, pos: Vector3, dir: Vector3) -> Node3D:
	var n := Node3D.new()
	n.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pos)
	root.add_child(n)
	return n


## Casa comprida viking: telhado com neve, porta acesa e frisos de neon. A frente (-Z) olha para a pista.
func _longhouse(root: Node3D, pos: Vector3, to_road: Vector3, neon: Color) -> void:
	var h: Node3D = _facing(root, pos, to_road)
	ProcMesh.box(h, Vector3(9.0, 4.0, 11.0), Vector3(0, 2.0, 0), WOOD, Vector3.ZERO, 0.9)
	var gable := PrismMesh.new()
	gable.size = Vector3(9.6, 5.6, 11.4)
	ProcMesh._add(h, gable, Vector3(0, 6.8, 0), Vector3.ZERO, ProcMesh.mat(WOOD.darkened(0.25), 0.9))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.box(h, Vector3(0.7, 8.0, 12.4), Vector3(sx * 2.75, 6.9, 0), SNOW, Vector3(0, 0, sx * 40.0), 1.0)
		KartVisuals._limb(h, Vector3(sx * 5.4, 3.7, -6.1), Vector3(-sx * 1.3, 11.4, -6.1), 0.24, WOOD.lightened(0.15)) # vigas cruzadas
		ProcMesh.sphere(h, 0.42, Vector3(-sx * 1.35, 11.6, -6.1), neon, Vector3.ONE, 0.2, 2.0)
		ProcMesh.box(h, Vector3(0.2, 3.8, 0.2), Vector3(sx * 4.5, 2.0, -5.5), neon, Vector3.ZERO, 0.3, 0.0, 1.8)
		ProcMesh.box(h, Vector3(1.4, 1.1, 0.2), Vector3(sx * 2.9, 2.4, -5.5), Color(1.0, 0.75, 0.35), Vector3.ZERO, 0.3, 0.0, 1.5)
	ProcMesh.box(h, Vector3(2.0, 3.0, 0.2), Vector3(0, 1.5, -5.55), Color(0.2, 0.12, 0.08))
	ProcMesh.cyl(h, 1.0, 0.25, Vector3(0, 6.3, -5.8), Color(0.7, 0.15, 0.2), Vector3(90, 0, 0))
	ProcMesh.cyl(h, 0.35, 0.4, Vector3(0, 6.3, -5.8), neon, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.0)


func _runestone(root: Node3D, pos: Vector3, to_road: Vector3, neon: Color, rng: RandomNumberGenerator) -> void:
	var s: Node3D = _facing(root, pos, to_road)
	s.rotate_object_local(Vector3.BACK, rng.randf_range(-0.12, 0.12))
	ProcMesh.rbox(s, Vector3(2.4, 5.4, 1.0), Vector3(0, 2.5, 0), Color(0.36, 0.4, 0.5), Vector3.ZERO, 0.95, 0.0, 0.0, 0.4)
	ProcMesh.rbox(s, Vector3(2.0, 0.4, 1.1), Vector3(0, 5.2, 0), SNOW, Vector3.ZERO, 1.0)
	for i in 3: # letras: uma haste e dois riscos inclinados
		var y: float = 4.2 - 1.35 * float(i)
		ProcMesh.box(s, Vector3(0.16, 1.0, 0.1), Vector3(-0.25, y, -0.52), neon, Vector3.ZERO, 0.3, 0.0, 2.2)
		for k in 2:
			ProcMesh.box(s, Vector3(0.14, 0.62, 0.1), Vector3(0.0, y + 0.25 - 0.42 * float(k), -0.52), neon, Vector3(0, 0, 50.0 if rng.randf() > 0.5 else -50.0), 0.3, 0.0, 2.2)


func _tree(root: Node3D, pos: Vector3, s: float) -> void:
	ProcMesh.cyl(root, 0.4, 2.0, pos + Vector3(0, 1.0, 0), WOOD).scale = Vector3.ONE * s
	for i in 3:
		var k: float = float(i)
		ProcMesh.cyl(root, 2.5, 3.2, pos + Vector3(0, (2.8 + 1.8 * k) * s, 0), Color(0.12, 0.34, 0.34), Vector3.ZERO, 0.0, 0.95).scale = Vector3.ONE * s * (1.0 - 0.22 * k)
		ProcMesh.cyl(root, 1.5, 1.8, pos + Vector3(0, (3.55 + 1.65 * k) * s, 0), SNOW, Vector3.ZERO, 0.0, 1.0).scale = Vector3.ONE * s * (1.0 - 0.22 * k)


func _crystals(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 4:
		var o := Vector3(rng.randf_range(-1.6, 1.6), 1.2, rng.randf_range(-1.6, 1.6))
		ProcMesh.cyl(root, 0.55, 3.6, pos + o, Color(0.45, 0.85, 1.0), Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)), 0.0, 0.1, 0.0, 0.7)


## Tocha de aldeia com fogo mágico.
func _brazier(root: Node3D, pos: Vector3, pink: bool) -> void:
	var c: Color = PINK if pink else CYAN
	ProcMesh.cyl(root, 0.18, 3.4, pos + Vector3(0, 1.7, 0), WOOD)
	ProcMesh.cyl(root, 0.35, 0.6, pos + Vector3(0, 3.5, 0), Color(0.25, 0.27, 0.32), Vector3.ZERO, 0.7, 0.5, 0.6)
	ProcMesh.sphere(root, 0.55, pos + Vector3(0, 4.1, 0), c, Vector3(1, 1.1, 1), 0.2, 2.2)
	ProcMesh.cyl(root, 0.42, 1.2, pos + Vector3(0, 4.9, 0), c, Vector3.ZERO, 0.0, 0.2, 0.0, 2.2)


# ---------- peças que se mexem

## A fenda do tempo: anel de energia por cima da pista, com pedras girando.
func _build_rift() -> void:
	var d: float = path.length * 0.5
	var frame := Node3D.new()
	frame.transform = Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP), path.point_at(d) + Vector3(0, 2.0, 0))
	add_child(frame)
	_rift = Node3D.new()
	frame.add_child(_rift)
	var ring: MeshInstance3D = ProcMesh.torus(_rift, 16.6, 17.6, Vector3.ZERO, PINK, Vector3(90, 0, 0))
	ring.material_override = ProcMesh.mat(PINK, 0.3, 0.0, 1.8)
	var ring2: MeshInstance3D = ProcMesh.torus(_rift, 18.0, 18.5, Vector3(0, 0, 0.6), CYAN, Vector3(90, 0, 0))
	ring2.material_override = ProcMesh.mat(CYAN, 0.3, 0.0, 1.8)
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		ProcMesh.rbox(_rift, Vector3(1.8, 2.6, 1.3), Vector3(cos(a), sin(a), 0) * 19.6, Color(0.34, 0.36, 0.48), Vector3(0, 0, rad_to_deg(a) + 90.0), 0.95)
	ProcMesh.merge_meshes(_rift)


func _ship(i: int) -> void:
	var ship := Node3D.new()
	ship.name = "FlyingShip%d" % i
	add_child(ship)
	var hull := Node3D.new()
	hull.scale = Vector3.ONE * 5.0
	ship.add_child(hull)
	var wood: Color = Color(0.45, 0.28, 0.16)
	var sail: Color = [Color(0.8, 0.18, 0.22), Color(0.2, 0.45, 0.8), Color(0.55, 0.25, 0.75)][i]
	FendaCast.hull(hull, wood)
	FendaCast.dragon_prow(hull, wood, sail)
	KartVisuals._limb(hull, Vector3(0, 0.6, 0), Vector3(0, 3.0, 0), 0.05, wood)
	KartVisuals._limb(hull, Vector3(-0.95, 2.8, 0), Vector3(0.95, 2.8, 0), 0.04, wood)
	for k in 5: # vela listrada
		ProcMesh.box(hull, Vector3(0.36, 1.5, 0.04), Vector3(-0.72 + 0.36 * float(k), 2.02, -0.06), sail if k % 2 == 0 else Color(0.95, 0.93, 0.88))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.cyl(hull, 0.2, 0.8, Vector3(sx * 0.62, 0.55, 0.7), Color(0.5, 0.55, 0.62), Vector3(90, 0, 0), -1.0, 0.4, 0.6)
		ProcMesh.cyl(hull, 0.16, 0.06, Vector3(sx * 0.62, 0.55, 1.12), CYAN, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.5)
	ProcMesh.merge_meshes(ship)
	_ships.append(ship)
