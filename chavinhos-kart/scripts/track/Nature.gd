class_name Nature
extends RefCounted
## Natureza das pistas: capim, pedras, árvores e morros. Tudo em MultiMesh (muitas cópias em poucos desenhos).

const CHUNKS: int = 8 # pedaços ao longo da pista: o que está fora da tela não é desenhado

static var _rocks: Array[ArrayMesh] = []
static var _cards: Dictionary = {}


## Pedra irregular (raio ~1), apoiada no chão. variant 0..2.
static func rock_mesh(variant: int) -> ArrayMesh:
	if _rocks.is_empty():
		for v in 3:
			_rocks.append(_make_rock(v))
	return _rocks[variant % 3]


static func _make_rock(variant: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 11 + variant * 7
	noise.frequency = 0.75
	var rows: int = 7
	var cols: int = 11
	var squash := Vector3(1.0, [0.8, 1.05, 0.65][variant], [0.85, 0.9, 1.15][variant])
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var line := PackedVector3Array()
		var phi: float = PI * float(r) / float(rows)
		for c in cols:
			var th: float = TAU * float(c) / float(cols)
			var p := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var k: float = 1.0 + noise.get_noise_3dv(p * 1.6) * 0.55
			p = p * k * squash
			p.y = maxf(p.y + 0.35, -0.15)
			line.append(p)
		grid.append(line)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		for c in cols:
			var d: int = (c + 1) % cols
			_facet(st, grid[r][c], grid[r][d], grid[r + 1][d])
			_facet(st, grid[r][c], grid[r + 1][d], grid[r + 1][c])
	return st.commit()


## Triângulo com normal própria (pedra fica com faces) e textura no tamanho certo.
static func _facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n: Vector3 = (b - a).cross(c - a)
	if n.length_squared() < 0.000001:
		return
	n = n.normalized()
	var outward: Vector3 = (a + b + c) / 3.0 - Vector3(0, 0.3, 0)
	var order: Array[Vector3] = [a, b, c]
	if n.dot(outward) > 0.0: # no Godot a frente é no sentido horário
		order = [a, c, b]
	else:
		n = -n
	for p in order:
		st.set_normal((n + p.normalized() * 0.7).normalized())
		st.set_uv(ProcMesh.box_uv(p, n))
		st.add_vertex(p)


## Tufo: 3 folhas de papel cruzadas com a foto do capim / galho.
static func _tuft_mesh() -> ArrayMesh:
	if _cards.has("tuft"):
		return _cards["tuft"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var side := Vector3.RIGHT.rotated(Vector3.UP, PI * 0.5 * float(i) + 0.4) * 0.6
		_card(st, -side, side, Vector3(0, 0.95, 0), Vector3.UP, Vector3.UP)
	_cards["tuft"] = st.commit()
	return _cards["tuft"] as ArrayMesh


static func _card(st: SurfaceTool, a: Vector3, b: Vector3, up: Vector3, na: Vector3, nb: Vector3) -> void:
	# frente e verso com a mesma luz (o verso automático do material fica preto)
	_card_side(st, a, b, up, na, nb, false)
	_card_side(st, a, b, up, na, nb, true)


static func _card_side(st: SurfaceTool, a: Vector3, b: Vector3, up: Vector3, na: Vector3, nb: Vector3, back: bool) -> void:
	var v: Array[Vector3] = [a, b, b + up, a, b + up, a + up]
	var uv: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]
	var n: Array[Vector3] = [na, nb, nb, na, nb, na]
	for i: int in ([0, 2, 1, 3, 5, 4] if back else [0, 1, 2, 3, 4, 5]):
		st.set_normal(n[i])
		st.set_uv(uv[i])
		st.add_vertex(v[i])


## Copa da árvore (raio ~1): galhos em volta de uma bola, com a luz calculada como se fosse redonda.
static func _crown_mesh() -> ArrayMesh:
	if _cards.has("crown"):
		return _cards["crown"] as ArrayMesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var y: float = 1.0 - 1.7 * float(i) / 15.0
		var a: float = float(i) * 2.399
		var flat: float = sqrt(maxf(1.0 - y * y, 0.0))
		var out := Vector3(cos(a) * flat, y, sin(a) * flat)
		var center: Vector3 = out * 0.55
		var u: Vector3 = out.cross(Vector3(0.3, 1.0, 0.2)).normalized().rotated(out, rng.randf_range(-0.6, 0.6)) * 0.72
		var w: Vector3 = (u.cross(out).normalized() + out * 0.35).normalized() * 0.72
		var n: Vector3 = (out + Vector3(0, 0.5, 0)).normalized()
		_card(st, center - u - w, center + u - w, w * 2.0, n, n)
	_cards["crown"] = st.commit()
	return _cards["crown"] as ArrayMesh


## Material de recorte (capim e folhas).
static func _cut_mat(tex: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ProcMesh.texture(tex)
	m.albedo_color = tint
	m.vertex_color_use_as_albedo = true # a cor de cada cópia varia um pouco
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.roughness = 1.0
	m.metallic_specular = 0.1
	return m


static func _multi(root: Node3D, mesh: Mesh, material: Material, xfs: Array[Transform3D], rng: RandomNumberGenerator, vary: float, reach: float, shadow: bool) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		var k: float = 1.0 - rng.randf() * vary
		mm.set_instance_color(i, Color(k, k * rng.randf_range(0.94, 1.0), k * rng.randf_range(0.8, 1.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.visibility_range_end = reach
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _spin(pos: Vector3, s: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), pos)


## Capim e pedrinhas nas duas beiradas da pista e atrás do muro.
static func borders(track: TrackBase, root: Node3D) -> void:
	var path: TrackPath = track.path
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var grass_mat: StandardMaterial3D = _cut_mat("capim.png", track.grass_tint)
	var rock_mat: StandardMaterial3D = ProcMesh.tex_mat("pedra.jpg", track.rock_tint, 2.0, 0.95)
	rock_mat = rock_mat.duplicate() as StandardMaterial3D
	rock_mat.vertex_color_use_as_albedo = true
	var edge: float = track.road_half_width + 1.5
	for c in CHUNKS:
		var from: float = path.length * float(c) / float(CHUNKS)
		var span: float = path.length / float(CHUNKS)
		var tufts: Array[Transform3D] = []
		var stones: Array[Array] = [[], [], []]
		for i in int(span * track.grass_density):
			var d: float = from + rng.randf() * span
			var side: float = 1.0 if rng.randf() < 0.5 else -1.0
			var lat: float = rng.randf_range(edge, track.wall_offset - 0.4)
			if rng.randf() < 0.3:
				lat = track.wall_offset + rng.randf_range(0.5, 7.0)
			tufts.append(_spin(path.point_at(d) + path.right_at(d) * side * lat - Vector3(0, 0.08, 0), rng.randf_range(0.55, 1.25), rng))
		for i in int(span * track.stone_density):
			var d: float = from + rng.randf() * span
			var side: float = 1.0 if rng.randf() < 0.5 else -1.0
			var beyond: bool = rng.randf() < 0.45
			var lat: float = track.wall_offset + rng.randf_range(1.5, 9.0) if beyond else rng.randf_range(edge, track.wall_offset - 0.6)
			var s: float = rng.randf_range(0.5, 1.7) if beyond else rng.randf_range(0.12, 0.34)
			(stones[rng.randi() % 3] as Array).append(_spin(path.point_at(d) + path.right_at(d) * side * lat - Vector3(0, 0.1, 0), s, rng))
		_multi(root, _tuft_mesh(), grass_mat, tufts, rng, 0.45, 150.0, false)
		for v in 3:
			var xfs: Array[Transform3D] = []
			xfs.assign(stones[v])
			_multi(root, rock_mesh(v), rock_mat, xfs, rng, 0.3, 170.0, false)


## Árvores longe da pista, em pequenos grupos. `free` = distância mínima até o centro da pista.
static func trees(track: TrackBase, root: Node3D, count: int, free: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var tries: int = 0
	while trunks.size() < count and tries < count * 5:
		tries += 1
		var a: float = rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(18.0, 290.0)
		var info: Dictionary = track.path.locate(p)
		if float(info["d2"]) < free * free:
			continue
		var h: float = rng.randf_range(4.0, 7.0)
		trunks.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(h * 0.07, h, h * 0.07)), p))
		for k in 4:
			var o := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.25, 0.7), rng.randf_range(-1.0, 1.0)) * h * 0.32
			crowns.append(_spin(p + Vector3(0, h * 1.1, 0) + o, h * rng.randf_range(0.38, 0.52), rng))
	var trunk := CylinderMesh.new()
	trunk.bottom_radius = 1.0
	trunk.top_radius = 0.6
	trunk.height = 1.4
	trunk.radial_segments = 8
	trunk.rings = 1
	for i in trunks.size():
		trunks[i].origin.y = 0.7 * trunks[i].basis.y.length()
	_multi(root, trunk, _bark(), trunks, rng, 0.3, 0.0, true)
	_multi(root, _crown_mesh(), _cut_mat("galho.png", track.leaf_tint), crowns, rng, 0.45, 0.0, true)


static func _bark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ProcMesh.texture("n_pedra.jpg")
	m.albedo_color = Color(0.5, 0.37, 0.25)
	m.vertex_color_use_as_albedo = true
	m.uv1_scale = Vector3(2, 3, 1)
	m.roughness = 1.0
	return m


## Morros em volta do mapa: tiram a sensação de chão plano sem fim.
static func hills(track: TrackBase, root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var m: StandardMaterial3D = ProcMesh.tex_mat(track.ground_tex, track.hill_tint, 14.0, 1.0)
	for i in 20:
		var a: float = TAU * float(i) / 20.0 + rng.randf_range(-0.12, 0.12)
		var r: float = rng.randf_range(70.0, 130.0)
		var pos := Vector3(cos(a), 0, sin(a)) * rng.randf_range(390.0, 470.0)
		var ball: MeshInstance3D = ProcMesh.sphere(root, 1.0, pos, Color.WHITE, Vector3(r, rng.randf_range(26.0, 62.0), r))
		ball.material_override = m
		for k in 5: # mata na encosta voltada para a pista
			if track.tree_count < 40:
				break
			var side: float = a + PI + rng.randf_range(-0.9, 0.9)
			var foot: Vector3 = pos + Vector3(cos(side), 0, sin(side)) * r * 0.93
			var s: float = rng.randf_range(7.0, 13.0)
			ProcMesh._add(root, rock_mesh(k), foot, Vector3.ZERO, ProcMesh.mat(Color(0.2, 0.36, 0.16), 0.95)).scale = Vector3(s * 1.5, s, s * 1.5)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Desenho dos obstáculos com colisão (o corpo físico fica no TrackBase).
static func obstacle(root: Node3D, kind: String, pos: Vector3, tint: Color, seed_v: int) -> void:
	var o := Node3D.new()
	o.position = pos
	o.rotation.y = float(seed_v) * 1.3
	root.add_child(o)
	var wood := Color(0.5, 0.34, 0.2)
	match kind:
		"tronco": # tora caída + toco
			var bark: StandardMaterial3D = ProcMesh.tex_mat("n_pedra.jpg", Color(0.42, 0.3, 0.2), 1.6, 1.0)
			ProcMesh.cyl(o, 0.62, 2.7, Vector3(0, 0.6, 0.25), wood, Vector3(90, 0, 0)).material_override = bark
			ProcMesh.cyl(o, 0.55, 0.06, Vector3(0, 0.6, 1.62), Color(0.8, 0.62, 0.4), Vector3(90, 0, 0))
			ProcMesh.cyl(o, 0.55, 0.06, Vector3(0, 0.6, -1.12), Color(0.8, 0.62, 0.4), Vector3(90, 0, 0))
			ProcMesh.cyl(o, 0.16, 0.9, Vector3(0.35, 1.25, 0.5), wood, Vector3(0, 0, -35), 0.1).material_override = bark
			ProcMesh.cyl(o, 0.5, 0.8, Vector3(-0.95, 0.4, -0.5), wood, Vector3.ZERO, 0.42).material_override = bark
			ProcMesh.cyl(o, 0.4, 0.05, Vector3(-0.95, 0.81, -0.5), Color(0.8, 0.62, 0.4))
		"pneus":
			for i in 3:
				var a: float = TAU * float(i) / 3.0
				for k in 3 if i == 0 else 2:
					ProcMesh.torus(o, 0.3, 0.72, Vector3(cos(a) * 0.78, 0.22 + 0.42 * float(k), sin(a) * 0.78),
						Color(0.09, 0.09, 0.1) if (i + k) % 3 != 0 else Color(0.85, 0.83, 0.78))
		"caixotes":
			var planks: StandardMaterial3D = ProcMesh.tex_mat("tabuas.jpg", Color(1.0, 0.9, 0.75), 1.4, 0.9)
			for b: Array in [[1.3, Vector3(-0.6, 0.65, 0.1), 8.0], [1.1, Vector3(0.75, 0.55, -0.3), 34.0], [0.9, Vector3(-0.1, 1.72, 0.0), 58.0]]:
				var s: float = b[0]
				var at: Vector3 = b[1]
				ProcMesh.box(o, Vector3(s, s, s), at, wood, Vector3(0, b[2], 0)).material_override = planks
				for e: float in [-0.46, 0.46]: # reforços da caixa
					ProcMesh.box(o, Vector3(s * 1.04, s * 0.12, s * 1.04), at + Vector3(0, s * e, 0), wood.darkened(0.35), Vector3(0, b[2], 0), 0.9)
		"barris":
			for b: Vector3 in [Vector3(-0.55, 0, 0.2), Vector3(0.6, 0, 0.35), Vector3(0.05, 0, -0.7)]:
				var c: MeshInstance3D = ProcMesh.cyl(o, 0.52, 1.35, b + Vector3(0, 0.67, 0), Color.WHITE)
				c.material_override = ProcMesh.tex_mat("n_metal.jpg", Color(0.75, 0.22, 0.14) if b.x < 0.5 else Color(0.22, 0.4, 0.55), 1.2, 0.6, 0.3)
				for y: float in [0.25, 0.68, 1.1]:
					ProcMesh.torus(o, 0.48, 0.57, b + Vector3(0, y, 0), Color(0.3, 0.3, 0.32), Vector3.ZERO, 0.6)
		"gelo":
			for i in 5:
				var a: float = TAU * float(i) / 5.0
				ProcMesh.cyl(o, 0.62, 2.6 - 0.35 * float(i % 3), Vector3(cos(a) * 0.62, 1.0, sin(a) * 0.62), Color(0.6, 0.88, 1.0),
					Vector3(sin(a) * 14.0, 0, -cos(a) * 14.0), 0.05, 0.1, 0.0, 0.25)
			_rock(o, Vector3(0, -0.1, 0), 1.15, Color(0.75, 0.85, 1.0), seed_v)
		_: # pedra
			_rock(o, Vector3(0, -0.1, 0), 1.5, tint, seed_v)
			_rock(o, Vector3(1.0, -0.1, 0.9), 0.6, tint, seed_v + 1)
			_rock(o, Vector3(-1.1, -0.1, 0.6), 0.45, tint, seed_v + 2)


static func _rock(o: Node3D, pos: Vector3, s: float, tint: Color, v: int) -> void:
	ProcMesh._add(o, rock_mesh(v), pos, Vector3(0, float(v) * 70.0, 0), ProcMesh.tex_mat("pedra.jpg", tint, 2.0, 0.95)).scale = Vector3.ONE * s
