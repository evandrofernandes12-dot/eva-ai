class_name FendaScenery
extends RefCounted
## Peças de cenário usadas em mais de uma pista da "Fenda do Tempo": céu estrelado, T-Rex, portal, ossos, naves...

const STONE: Color = Color(0.5, 0.49, 0.48)
const BONE: Color = Color(0.9, 0.87, 0.78)


static func sky_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## Nó na posição `pos` com a frente (-Z) virada para `dir`.
static func facing(root: Node3D, pos: Vector3, dir: Vector3) -> Node3D:
	var n := Node3D.new()
	n.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pos)
	root.add_child(n)
	return n


static func stars(root: Node3D, rng: RandomNumberGenerator, amount: int, lowest: float = 0.22) -> void:
	var star: StandardMaterial3D = sky_mat(Color(0.95, 0.97, 1.0))
	for i in amount:
		var a: float = rng.randf() * TAU
		var up: float = rng.randf_range(lowest, 1.35)
		var s: float = rng.randf_range(0.9, 2.4)
		var pos := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)) * 540.0
		var mi: MeshInstance3D = ProcMesh.box(root, Vector3.ONE, pos, Color.WHITE, Vector3(45, 45, 0))
		mi.scale = Vector3.ONE * s
		mi.material_override = star


## Planeta no céu; `rings` = cores dos anéis, de dentro para fora.
static func planet(root: Node3D, pos: Vector3, radius: float, color: Color, rings: Array[Color], tilt: Vector3) -> void:
	ProcMesh.sphere(root, radius, pos, Color.WHITE).material_override = sky_mat(color)
	for k in 3: # faixas de nuvem
		ProcMesh.sphere(root, radius * 1.004, pos + Vector3(0, radius * (0.45 - 0.42 * float(k)), 0), Color.WHITE, Vector3(sqrt(1.0 - pow(0.45 - 0.42 * float(k), 2.0)), 0.09, sqrt(1.0 - pow(0.45 - 0.42 * float(k), 2.0)))) \
			.material_override = sky_mat(color.lightened(0.18) if k % 2 == 0 else color.darkened(0.15))
	var inner: float = radius * 1.3
	for c in rings:
		var ring: MeshInstance3D = ProcMesh.torus(root, inner, inner + radius * 0.27, pos, Color.WHITE, tilt)
		ring.material_override = sky_mat(c)
		ring.scale = Vector3(1.0, 0.02, 1.0)
		inner += radius * 0.31


## T-Rex de pé (uns 23 m de altura), de frente para -Z.
static func rex(parent: Node3D, green: Color) -> void:
	ProcMesh.sphere(parent, 5.0, Vector3(0, 11.0, 0), green, Vector3(0.85, 1.0, 1.45))
	KartVisuals._limb(parent, Vector3(0, 13.5, -4.5), Vector3(0, 19.0, -7.0), 2.5, green)
	ProcMesh.sphere(parent, 3.2, Vector3(0, 20.5, -7.6), green, Vector3(0.9, 0.95, 1.1))
	ProcMesh.rbox(parent, Vector3(4.4, 2.6, 6.0), Vector3(0, 20.4, -11.6), green)
	ProcMesh.rbox(parent, Vector3(3.8, 1.2, 5.2), Vector3(0, 17.6, -10.8), green.darkened(0.2), Vector3(18, 0, 0))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(parent, 0.7, Vector3(sx * 2.5, 21.8, -8.8), Color(1.0, 0.8, 0.2), Vector3.ONE, 0.2, 2.5)
		for i in 5:
			ProcMesh.cyl(parent, 0.32, 1.1, Vector3(sx * 1.8, 18.7, -14.0 + 1.1 * float(i)), Color(1, 1, 0.92), Vector3(180, 0, 0), 0.0)
		KartVisuals._limb(parent, Vector3(sx * 3.0, 9.5, 1.0), Vector3(sx * 3.8, 5.5, -1.6), 2.2, green)
		KartVisuals._limb(parent, Vector3(sx * 3.8, 5.5, -1.6), Vector3(sx * 3.8, 1.5, 0.6), 1.2, green)
		ProcMesh.rbox(parent, Vector3(2.8, 1.4, 4.4), Vector3(sx * 3.8, 0.8, -0.8), green.darkened(0.2))
		KartVisuals._limb(parent, Vector3(sx * 2.8, 13.0, -6.0), Vector3(sx * 2.5, 11.4, -8.4), 0.55, green)
	KartVisuals._limb(parent, Vector3(0, 11.0, 5.5), Vector3(0, 9.5, 12.0), 2.4, green)
	KartVisuals._limb(parent, Vector3(0, 9.5, 12.0), Vector3(0, 10.5, 18.0), 1.3, green)


## T-Rex com couro de textura, já em poucas malhas (para se mexer sem pesar).
static func live_rex(parent: Node3D, skin: Color, s: float) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var body := Node3D.new()
	body.scale = Vector3.ONE * s
	pivot.add_child(body)
	rex(body, skin)
	for i in 6: # crista
		ProcMesh.cyl(body, 0.9, 2.4, Vector3(0, 21.0 - 1.9 * float(i), -5.0 + 2.6 * float(i)), skin.darkened(0.45), Vector3(35, 0, 0), 0.0)
	texturize(body, "n_pedra.jpg", 3.0)
	ProcMesh.merge_meshes(pivot)
	return pivot


## Põe a textura nas peças opacas e sem brilho, mantendo a cor de cada uma.
static func texturize(node: Node3D, file: String, meters: float, metal: float = 0.0) -> void:
	for c in node.get_children():
		var mi: MeshInstance3D = c as MeshInstance3D
		if mi == null:
			if c is Node3D:
				texturize(c as Node3D, file, meters, metal)
			continue
		var m: StandardMaterial3D = mi.material_override as StandardMaterial3D
		if m == null or m.emission_enabled or m.albedo_texture != null or m.albedo_color.a < 0.99:
			continue
		var k: Color = m.albedo_color
		mi.material_override = ProcMesh.tex_mat(file, Color(minf(k.r * 1.25, 1.0), minf(k.g * 1.25, 1.0), minf(k.b * 1.25, 1.0)), meters, 0.6 if metal > 0.0 else 0.95, metal)


## Portal do tempo por cima da pista. Devolve o anel, que a pista faz girar.
static func rift(track: TrackBase, d: float, inside: Color, outside: Color) -> Node3D:
	var frame: Node3D = facing(track, track.path.point_at(d) + Vector3(0, 2.0, 0), track.path.tangent_at(d))
	var spin := Node3D.new()
	frame.add_child(spin)
	ProcMesh.torus(spin, 16.6, 17.6, Vector3.ZERO, inside, Vector3(90, 0, 0)).material_override = ProcMesh.mat(inside, 0.3, 0.0, 1.8)
	ProcMesh.torus(spin, 18.0, 18.5, Vector3(0, 0, 0.6), outside, Vector3(90, 0, 0)).material_override = ProcMesh.mat(outside, 0.3, 0.0, 1.8)
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		ProcMesh.rbox(spin, Vector3(1.8, 2.6, 1.3), Vector3(cos(a), sin(a), 0) * 19.6, Color(0.34, 0.36, 0.48), Vector3(0, 0, rad_to_deg(a) + 90.0), 0.95)
	ProcMesh.merge_meshes(spin)
	return spin


## Pedaço de osso (cápsula) ligando dois pontos.
static func _bone(root: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	KartVisuals._limb(root, a, b, r, BONE)


## Costelas de um dinossauro gigante; `half` = meia largura, `high` = altura.
static func ribs(root: Node3D, pos: Vector3, dir: Vector3, half: float, high: float, count: int) -> void:
	var n: Node3D = facing(root, pos, dir)
	var gap: float = half * 0.3
	for i in count:
		var z: float = -gap * float(i)
		for sx: float in [-1.0, 1.0]:
			var p: Array[Vector3] = [Vector3(sx * half, -0.5, z), Vector3(sx * half * 1.08, high * 0.45, z), Vector3(sx * half * 0.8, high * 0.8, z), Vector3(0, high, z)]
			for k in 3:
				_bone(n, p[k], p[k + 1], half * (0.045 - 0.006 * float(k)))
		ProcMesh.sphere(n, half * 0.09, Vector3(0, high, z), BONE, Vector3(0.9, 1.0, 1.3), 0.95)
	_bone(n, Vector3(0, high, gap), Vector3(0, high, -gap * float(count)), half * 0.045)


## Caveira de dinossauro com `s` metros de comprimento, mais ou menos, de frente para -Z.
static func skull(root: Node3D, pos: Vector3, dir: Vector3, s: float) -> void:
	var n: Node3D = facing(root, pos, dir)
	n.scale = Vector3.ONE * s
	ProcMesh.sphere(n, 0.36, Vector3(0, 0.42, 0.18), BONE, Vector3(0.9, 0.85, 1.0), 0.95)
	ProcMesh.rbox(n, Vector3(0.42, 0.26, 0.62), Vector3(0, 0.38, -0.32), BONE, Vector3(6, 0, 0), 0.95)
	ProcMesh.rbox(n, Vector3(0.38, 0.1, 0.66), Vector3(0, 0.09, -0.26), BONE.darkened(0.1), Vector3(-8, 0, 0), 0.95)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(n, 0.12, Vector3(sx * 0.26, 0.5, 0.0), Color(0.1, 0.08, 0.08), Vector3(0.6, 1.0, 1.0), 0.95)
		ProcMesh.sphere(n, 0.04, Vector3(sx * 0.12, 0.46, -0.6), Color(0.1, 0.08, 0.08), Vector3.ONE, 0.95)
		for i in 5:
			ProcMesh.cyl(n, 0.03, 0.13, Vector3(sx * 0.18, 0.22, -0.56 + 0.12 * float(i)), Color(1, 1, 0.92), Vector3(180, 0, 0), 0.0)


## Palmeira de folhas arqueadas.
static func palm(root: Node3D, pos: Vector3, h: float, lean: float) -> void:
	var trunk := Color(0.46, 0.33, 0.2)
	var top: Vector3 = pos + Vector3(lean, h, lean * 0.4)
	KartVisuals._limb(root, pos, pos + Vector3(lean * 0.35, h * 0.5, 0), 0.3, trunk)
	KartVisuals._limb(root, pos + Vector3(lean * 0.35, h * 0.5, 0), top, 0.24, trunk)
	for i in 7:
		var leaf := Node3D.new()
		leaf.position = top
		leaf.rotation.y = TAU * float(i) / 7.0 + lean
		root.add_child(leaf)
		ProcMesh.box(leaf, Vector3(0.75, 0.07, 1.9), Vector3(0, 0.25, -0.9), Color(0.22, 0.5, 0.2), Vector3(16, 0, 0), 0.9)
		ProcMesh.box(leaf, Vector3(0.55, 0.06, 1.8), Vector3(0, 0.0, -2.5), Color(0.26, 0.56, 0.22), Vector3(-26, 0, 0), 0.9)


## Nave caída, com o bico enfiado no chão. `s` = escala (1 = uns 9 m).
static func wreck(root: Node3D, pos: Vector3, dir: Vector3, s: float, paint: Color, glow: Color) -> void:
	var n: Node3D = facing(root, pos, dir)
	n.scale = Vector3.ONE * s
	n.rotate_object_local(Vector3.RIGHT, -0.3)
	n.rotate_object_local(Vector3.BACK, 0.22)
	var steel := Color(0.52, 0.55, 0.6)
	ProcMesh.sphere(n, 1.6, Vector3(0, 1.2, 0), steel, Vector3(1.0, 0.8, 2.6), 0.6)
	ProcMesh.sphere(n, 0.95, Vector3(0, 2.1, -1.4), Color(0.12, 0.16, 0.22), Vector3(1.0, 0.7, 1.5), 0.3)
	ProcMesh.rbox(n, Vector3(0.7, 0.15, 5.0), Vector3(0, 2.4, 1.4), paint, Vector3(6, 0, 0), 0.6)
	ProcMesh.rbox(n, Vector3(4.2, 0.22, 2.0), Vector3(2.7, 1.2, 1.2), paint, Vector3(0, -24, 10), 0.6)
	ProcMesh.rbox(n, Vector3(1.8, 0.22, 1.6), Vector3(-1.9, 1.1, 1.0), paint, Vector3(0, 24, -14), 0.6) # asa quebrada
	ProcMesh.rbox(n, Vector3(0.2, 2.2, 1.4), Vector3(0, 3.0, 3.2), paint, Vector3(-24, 0, 0), 0.6)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.cyl(n, 0.6, 1.6, Vector3(sx * 0.9, 1.3, 3.8), steel.darkened(0.3), Vector3(90, 0, 0), 0.75, 0.6)
		ProcMesh.cyl(n, 0.55, 0.1, Vector3(sx * 0.9, 1.3, 4.62), glow, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 1.8 if sx > 0.0 else 0.4)
	for i in 4: # estrutura aparecendo no rasgo
		ProcMesh.torus(n, 1.25, 1.4, Vector3(-0.1, 1.2, -0.6 + 0.6 * float(i)), Color(0.25, 0.26, 0.3), Vector3(90, 0, 0))
