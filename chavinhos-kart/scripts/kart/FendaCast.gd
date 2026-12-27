class_name FendaCast
extends RefCounted
## Elenco "Fenda do Tempo" (personagens originais): vikings, dinossauros e magia no espaço.
## Cada função monta peças dentro de um KartVisuals, com as mesmas coordenadas (frente = -Z).

const NEON: Color = Color(0.2, 0.95, 1.0)
const GOLD: Color = Color(0.95, 0.74, 0.25)
const STEEL: Color = Color(0.62, 0.68, 0.76)
const WOOD: Color = Color(0.5, 0.31, 0.17)
const BONE: Color = Color(0.95, 0.92, 0.82)
const DINO: Color = Color(0.36, 0.66, 0.3)
const SUIT: Color = Color(0.94, 0.95, 0.97)


# ===================================================================== Brunhild Trovão

## Barco viking com cabeça de dragão, escudos e duas turbinas.
static func longship(v: KartVisuals, wood: Color, accent: Color) -> Vector3:
	var b: Node3D = v._body
	hull(b, wood)
	ProcMesh.rbox(b, Vector3(0.95, 0.06, 1.7), Vector3(0, 0.55, 0.05), wood.darkened(0.35)) # piso
	dragon_prow(b, wood, accent)
	# popa enrolada
	KartVisuals._limb(b, Vector3(0, 0.95, 1.36), Vector3(0, 1.22, 1.6), 0.07, wood.darkened(0.15))
	KartVisuals._limb(b, Vector3(0, 1.22, 1.6), Vector3(0, 1.45, 1.56), 0.055, wood.darkened(0.15))
	ProcMesh.sphere(b, 0.09, Vector3(0, 1.48, 1.5), GOLD, Vector3.ONE, 0.3)
	# escudos redondos nas laterais, com o centro aceso
	var cols: Array[Color] = [accent, Color(0.92, 0.88, 0.78), Color(0.18, 0.4, 0.62)]
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var p := Vector3(sx * 0.63, 0.9, -0.38 + 0.44 * float(i))
			ProcMesh.cyl(b, 0.24, 0.05, p, cols[i], Vector3(0, 0, 90), -1.0, 0.6)
			ProcMesh.torus(b, 0.2, 0.25, p, STEEL, Vector3(0, 0, 90), 0.8)
			ProcMesh.sphere(b, 0.075, p + Vector3(sx * 0.03, 0, 0), NEON, Vector3.ONE, 0.2, 1.8)
		# turbina
		var t := Vector3(sx * 0.42, 1.12, 1.12)
		ProcMesh.cyl(b, 0.2, 0.62, t, STEEL, Vector3(90, 0, 0), 0.16, 0.3, 0.6)
		ProcMesh.torus(b, 0.14, 0.23, t + Vector3(0, 0, -0.31), GOLD, Vector3(90, 0, 0), 0.8)
		ProcMesh.cyl(b, 0.14, 0.02, t + Vector3(0, 0, -0.32), KartVisuals.DARK, Vector3(90, 0, 0))
		ProcMesh.cyl(b, 0.13, 0.04, t + Vector3(0, 0, 0.32), NEON, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.5)
		KartVisuals._limb(b, t + Vector3(0, -0.15, 0), Vector3(sx * 0.36, 0.72, 0.95), 0.05, KartVisuals.DARK)
		v._exhaust_points.append(t + Vector3(0, 0, 0.45))
	for z: float in [-0.88, 0.95]: # eixos
		ProcMesh.cyl(b, 0.05, 1.7, Vector3(0, 0.44, z), KartVisuals.DARK, Vector3(0, 0, 90))
	v._spoked_wheel(Vector3(-0.86, 0.42, -0.88), 0.42, wood.lightened(0.15))
	v._spoked_wheel(Vector3(0.86, 0.42, -0.88), 0.42, wood.lightened(0.15))
	v._knobby_wheel(Vector3(-0.88, 0.48, 0.95), 0.48, 0.4)
	v._knobby_wheel(Vector3(0.88, 0.48, 0.95), 0.48, 0.4)
	return Vector3(0, 0.86, 0.25)


## Casco de tábuas (malha própria): largo no meio, pontudo e mais alto nas pontas.
static func hull(parent: Node3D, wood: Color) -> void:
	var n: int = 14
	var rings: Array[PackedVector3Array] = []
	for i in n + 1:
		var t: float = -1.0 + 2.0 * float(i) / float(n)
		var a: float = absf(t)
		var w: float = 0.6 * (1.0 - pow(a, 2.6)) + 0.03
		var top: float = 0.88 + 0.3 * pow(a, 3.0)
		var low: float = 0.36 + 0.34 * pow(a, 3.0)
		var z: float = t * 1.42
		var ring := PackedVector3Array()
		for q: Vector2 in [Vector2(-1.0, 1.0), Vector2(-0.96, 0.62), Vector2(-0.78, 0.26), Vector2(-0.3, 0.0),
				Vector2(0.3, 0.0), Vector2(0.78, 0.26), Vector2(0.96, 0.62), Vector2(1.0, 1.0)]:
			ring.append(Vector3(q.x * w, lerpf(low, top, q.y), z))
		rings.append(ring)
	for shade in 2: # tábuas claras e escuras alternadas
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		for k in 7:
			if k % 2 != shade:
				continue
			for i in n:
				var q: Array[Vector3] = [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]
				var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
				var nrm: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
				if nrm.dot(mid - Vector3(0, 0.85, mid.z * 0.8)) < 0.0:
					nrm = -nrm
				for tri: Array in [[0, 1, 2], [0, 2, 3]]:
					var p0: Vector3 = q[tri[0]]
					var p1: Vector3 = q[tri[1]]
					var p2: Vector3 = q[tri[2]]
					var flip: bool = (p1 - p0).cross(p2 - p0).dot(nrm) > 0.0
					verts.append_array(PackedVector3Array([p0, p2, p1] if flip else [p0, p1, p2]))
					normals.append_array(PackedVector3Array([nrm, nrm, nrm]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.set_meta("flat", [verts, normals])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = two_sided(wood if shade == 0 else wood.darkened(0.22))
		parent.add_child(mi)
	for sx: int in [0, 7]: # borda de cima
		for i in n:
			KartVisuals._limb(parent, rings[i][sx], rings[i + 1][sx], 0.035, wood.darkened(0.35))


static var _two_sided: Dictionary = {}

static func two_sided(color: Color) -> StandardMaterial3D:
	if not _two_sided.has(color):
		var m: StandardMaterial3D = ProcMesh.mat(color, 0.85).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_two_sided[color] = m
	return _two_sided[color] as StandardMaterial3D


## Pescoço e cabeça de dragão na proa, de olhos acesos.
static func dragon_prow(b: Node3D, wood: Color, accent: Color) -> void:
	var neck: Array[Vector3] = [Vector3(0, 0.85, -1.36), Vector3(0, 1.1, -1.6), Vector3(0, 1.36, -1.64), Vector3(0, 1.55, -1.56)]
	for i in 3:
		KartVisuals._limb(b, neck[i], neck[i + 1], 0.1 - 0.01 * float(i), wood)
	for i in 4: # crista
		ProcMesh.cyl(b, 0.05, 0.16, neck[i] + Vector3(0, 0.05, 0.12), accent, Vector3(50, 0, 0), 0.0)
	var h := Vector3(0, 1.62, -1.68)
	ProcMesh.sphere(b, 0.15, h, wood, Vector3(0.95, 0.9, 1.1))
	ProcMesh.rbox(b, Vector3(0.19, 0.11, 0.32), h + Vector3(0, 0.0, -0.22), wood)
	ProcMesh.rbox(b, Vector3(0.16, 0.06, 0.26), h + Vector3(0, -0.12, -0.18), wood.darkened(0.2), Vector3(14, 0, 0))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(b, 0.045, h + Vector3(sx * 0.1, 0.07, -0.1), NEON, Vector3.ONE, 0.2, 2.5)
		ProcMesh.cyl(b, 0.04, 0.22, h + Vector3(sx * 0.09, 0.17, 0.1), GOLD, Vector3(45, 0, 0), 0.0)
		ProcMesh.cyl(b, 0.02, 0.07, h + Vector3(sx * 0.06, -0.07, -0.35), BONE, Vector3(180, 0, 0), 0.0)


## Capacete, tranças, gola de pele, capa e placas da armadura.
static func brunhild(d: Node3D, hd: Node3D) -> void:
	var hair: Color = Color(0.96, 0.72, 0.28)
	var fur: Color = Color(0.9, 0.87, 0.8)
	# capacete de aço com faixa dourada, runa acesa e chifres
	ProcMesh.sphere(hd, 0.31, Vector3(0, 0.98, 0.03), STEEL, Vector3(1.0, 0.78, 1.0), 0.35)
	ProcMesh.torus(hd, 0.265, 0.325, Vector3(0, 0.95, 0.02), GOLD, Vector3.ZERO, 0.8)
	ProcMesh.rbox(hd, Vector3(0.07, 0.2, 0.05), Vector3(0, 0.98, -0.3), GOLD, Vector3(-8, 0, 0), 0.3, 0.8)
	ProcMesh.sphere(hd, 0.045, Vector3(0, 1.03, -0.32), NEON, Vector3.ONE, 0.2, 2.5)
	for sx: float in [-1.0, 1.0]:
		KartVisuals._limb(hd, Vector3(sx * 0.28, 1.03, 0.02), Vector3(sx * 0.44, 1.1, 0.02), 0.065, BONE)
		KartVisuals._limb(hd, Vector3(sx * 0.44, 1.1, 0.02), Vector3(sx * 0.5, 1.26, 0.0), 0.05, BONE)
		ProcMesh.cyl(hd, 0.045, 0.18, Vector3(sx * 0.49, 1.36, -0.01), BONE, Vector3(0, 0, sx * 8.0), 0.0)
		ProcMesh.torus(hd, 0.05, 0.085, Vector3(sx * 0.31, 1.045, 0.02), GOLD, Vector3(0, 0, 66.0 * -sx), 0.8)
		# trança comprida caindo na frente do ombro
		for i in 5:
			var k: float = float(i)
			ProcMesh.sphere(hd, 0.085 - 0.007 * k, Vector3(sx * (0.27 + 0.012 * k), 0.8 - 0.1 * k, -0.1 - 0.035 * k), hair, Vector3(1.0, 0.85, 1.0), 0.8)
		ProcMesh.sphere(hd, 0.062, Vector3(sx * 0.325, 0.31, -0.27), NEON, Vector3(1.0, 0.6, 1.0), 0.2, 1.8)
		ProcMesh.cyl(hd, 0.05, 0.1, Vector3(sx * 0.33, 0.24, -0.28), hair, Vector3.ZERO, 0.03)
		ProcMesh.rbox(hd, Vector3(0.1, 0.028, 0.03), Vector3(sx * 0.1, 0.915, -0.27), hair.darkened(0.25), Vector3(0, 0, sx * 14.0)) # sobrancelha
		ProcMesh.rbox(hd, Vector3(0.1, 0.025, 0.02), Vector3(sx * 0.15, 0.75, -0.235), Color(0.2, 0.5, 0.9), Vector3(0, sx * -30.0, sx * 12.0)) # pintura de guerra
	ProcMesh.rbox(hd, Vector3(0.12, 0.025, 0.03), Vector3(0, 0.695, -0.24), Color(0.75, 0.3, 0.28)) # boca
	# gola de pele
	for i in 10:
		var a: float = TAU * float(i) / 10.0
		ProcMesh.sphere(d, 0.1, Vector3(cos(a) * 0.27, 0.55, sin(a) * 0.2), fur, Vector3(1.1, 0.8, 1.1), 1.0)
	ProcMesh.rbox(d, Vector3(0.58, 0.6, 0.07), Vector3(0, 0.24, 0.25), Color(0.62, 0.12, 0.16), Vector3(-8, 0, 0)) # capa
	ProcMesh.rbox(d, Vector3(0.42, 0.26, 0.06), Vector3(0, 0.36, -0.19), STEEL, Vector3.ZERO, 0.35, 0.5)           # peitoral
	ProcMesh.sphere(d, 0.06, Vector3(0, 0.38, -0.23), NEON, Vector3(1, 1, 0.5), 0.2, 2.5)
	ProcMesh.rbox(d, Vector3(0.59, 0.09, 0.42), Vector3(0, 0.1, 0), Color(0.35, 0.2, 0.1))                          # cinto
	ProcMesh.rbox(d, Vector3(0.14, 0.12, 0.05), Vector3(0, 0.1, -0.21), GOLD, Vector3.ZERO, 0.3, 0.8)


# ===================================================================== Rexton

## Foguete deitado com rodas, asas e três propulsores.
static func rocket(v: KartVisuals, white: Color, orange: Color) -> Vector3:
	var b: Node3D = v._body
	var y: float = 0.78
	ProcMesh.cyl(b, 0.47, 0.8, Vector3(0, y, -0.4), white, Vector3(90, 0, 0), 0.54, 0.35)
	ProcMesh.cyl(b, 0.54, 1.0, Vector3(0, y, 0.5), white, Vector3(90, 0, 0), 0.46, 0.35)
	ProcMesh.cyl(b, 0.47, 0.42, Vector3(0, y, -1.0), orange, Vector3(-90, 0, 0), 0.3, 0.35)
	ProcMesh.sphere(b, 0.305, Vector3(0, y, -1.2), orange, Vector3(1, 1, 1.35), 0.35)
	ProcMesh.sphere(b, 0.07, Vector3(0, y, -1.62), Color(1.0, 0.85, 0.3), Vector3.ONE, 0.2, 2.0)
	for z: float in [-0.76, 0.78]: # anéis
		ProcMesh.torus(b, 0.45, 0.53, Vector3(0, y, z), STEEL, Vector3(90, 0, 0), 0.7)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.35, 0.1]: # escotilhas
			ProcMesh.cyl(b, 0.13, 0.05, Vector3(sx * 0.53, y + 0.08, z), GOLD, Vector3(0, 0, 90), -1.0, 0.3, 0.8)
			ProcMesh.cyl(b, 0.09, 0.07, Vector3(sx * 0.53, y + 0.08, z), NEON, Vector3(0, 0, 90), -1.0, 0.2, 0.0, 1.3)
		# asa e propulsor lateral
		ProcMesh.rbox(b, Vector3(0.62, 0.07, 0.5), Vector3(sx * 0.6, y + 0.28, 1.05), orange, Vector3(0, sx * -18.0, sx * 32.0))
		var t := Vector3(sx * 0.4, 0.62, 1.2)
		ProcMesh.cyl(b, 0.17, 0.5, t, STEEL, Vector3(90, 0, 0), -1.0, 0.35, 0.6)
		ProcMesh.sphere(b, 0.17, t + Vector3(0, 0, -0.25), orange)
		ProcMesh.cyl(b, 0.12, 0.04, t + Vector3(0, 0, 0.25), Color(1.0, 0.6, 0.15), Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.5)
		v._exhaust_points.append(t + Vector3(0, 0, 0.4))
	# bocal principal
	ProcMesh.cyl(b, 0.24, 0.4, Vector3(0, y + 0.05, 1.18), KartVisuals.DARK, Vector3(90, 0, 0), 0.38, 0.4, 0.6)
	ProcMesh.cyl(b, 0.32, 0.04, Vector3(0, y + 0.05, 1.37), Color(1.0, 0.6, 0.15), Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.5)
	# abertura onde o piloto senta
	ProcMesh.sphere(b, 0.5, Vector3(0, y + 0.47, 0.12), Color(0.1, 0.11, 0.15), Vector3(0.85, 0.14, 1.1))
	ProcMesh.torus(b, 0.37, 0.45, Vector3(0, y + 0.48, 0.12), orange).scale = Vector3(1.0, 0.8, 1.25)
	for z: float in [-0.82, 0.95]:
		ProcMesh.cyl(b, 0.05, 1.7, Vector3(0, 0.44, z), KartVisuals.DARK, Vector3(0, 0, 90))
	v._wheel(Vector3(-0.86, 0.42, -0.82), 0.42, 0.34, KartVisuals.DARK, orange, true)
	v._wheel(Vector3(0.86, 0.42, -0.82), 0.42, 0.34, KartVisuals.DARK, orange, true)
	v._wheel(Vector3(-0.9, 0.48, 0.95), 0.48, 0.42, KartVisuals.DARK, orange, false)
	v._wheel(Vector3(0.9, 0.48, 0.95), 0.48, 0.42, KartVisuals.DARK, orange, false)
	return Vector3(0, 1.0, 0.18)


## T-Rex astronauta: cabeção no capacete de vidro e bracinhos que não alcançam o volante.
static func rexton(v: KartVisuals, d: Node3D, hd: Node3D, rig: Dictionary) -> void:
	var belly: Color = Color(0.86, 0.88, 0.6)
	var dark: Color = DINO.darkened(0.3)
	var orange: Color = Color(1.0, 0.5, 0.12)
	# corpo gordinho no macacão espacial
	ProcMesh.sphere(d, 0.37, Vector3(0, 0.24, 0.03), SUIT, Vector3(1.0, 1.05, 0.9), 0.8)
	ProcMesh.torus(d, 0.33, 0.39, Vector3(0, 0.1, 0.03), orange, Vector3.ZERO).scale = Vector3(1, 0.9, 0.9)
	ProcMesh.rbox(d, Vector3(0.26, 0.17, 0.08), Vector3(0, 0.27, -0.31), STEEL, Vector3(-6, 0, 0), 0.4, 0.4) # painel
	for i in 3:
		ProcMesh.sphere(d, 0.028, Vector3(-0.07 + 0.07 * float(i), 0.29, -0.36), [Color(1, 0.25, 0.2), Color(1, 0.85, 0.2), Color(0.3, 1, 0.4)][i], Vector3.ONE, 0.3, 1.8)
	ProcMesh.rbox(d, Vector3(0.42, 0.42, 0.18), Vector3(0, 0.3, 0.38), STEEL, Vector3.ZERO, 0.4, 0.4) # mochila de oxigênio
	for sx: float in [-0.12, 0.12]:
		ProcMesh.capsule(d, 0.075, 0.4, Vector3(sx, 0.32, 0.49), orange)
	# rabo saindo por trás, por cima dos propulsores
	var tail: Array[Vector3] = [Vector3(0, 0.08, 0.3), Vector3(0, 0.1, 0.62), Vector3(0.05, 0.2, 0.9), Vector3(0.14, 0.38, 1.1), Vector3(0.24, 0.58, 1.2)]
	for i in 4:
		KartVisuals._limb(d, tail[i], tail[i + 1], 0.17 - 0.038 * float(i), DINO)
		ProcMesh.cyl(d, 0.055, 0.14, tail[i + 1] + Vector3(0, 0.17 - 0.03 * float(i), 0), dark, Vector3.ZERO, 0.0)
	# pernas grossas
	var feet: Vector3 = (rig["feet"] as Vector3) - (rig["seat"] as Vector3)
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * 0.17, feet.y + 0.08, feet.z)
		var knee := Vector3(sx * 0.21, 0.06, feet.z * 0.7)
		KartVisuals._limb(d, Vector3(sx * 0.16, 0.05, -0.05), knee, 0.13, SUIT)
		KartVisuals._limb(d, knee, foot, 0.1, SUIT)
		ProcMesh.rbox(d, Vector3(0.21, 0.14, 0.3), foot + Vector3(0, -0.02, -0.06), orange)
	# bracinhos curtos: apontam para o volante, mas não chegam lá
	for sx: float in [-1.0, 1.0]:
		var hand := Vector3(sx * 0.2, 0.37, -0.42)
		var parts: Array[Node3D] = [
			KartVisuals._limb(d, Vector3(sx * 0.28, 0.42, -0.14), Vector3(sx * 0.27, 0.32, -0.29), 0.065, SUIT),
			KartVisuals._limb(d, Vector3(sx * 0.27, 0.32, -0.29), hand, 0.05, DINO),
			ProcMesh.sphere(d, 0.06, hand, DINO),
		]
		for k: float in [-0.03, 0.03]:
			parts.append(ProcMesh.cyl(d, 0.02, 0.08, hand + Vector3(k, 0.02, -0.07), BONE, Vector3(-90, 0, 0), 0.0))
		if sx > 0.0:
			v._arm_r.append_array(parts)
	v._cheer = Node3D.new()
	v._cheer.position = Vector3(0.3, 0.32, -0.1)
	v._cheer.visible = false
	d.add_child(v._cheer)
	KartVisuals._limb(v._cheer, Vector3(-0.03, 0.1, 0), Vector3(0.14, 0.32, 0), 0.065, SUIT)
	KartVisuals._limb(v._cheer, Vector3(0.14, 0.32, 0), Vector3(0.1, 0.58, -0.02), 0.05, DINO)
	ProcMesh.sphere(v._cheer, 0.07, Vector3(0.1, 0.62, -0.02), DINO)
	# cabeça: crânio, focinho, dentes e cara de bravo
	KartVisuals._limb(hd, Vector3(0, 0.5, 0.02), Vector3(0, 0.8, 0.04), 0.17, DINO)
	ProcMesh.sphere(hd, 0.28, Vector3(0, 0.98, 0.05), DINO, Vector3(1.0, 0.92, 1.05))
	ProcMesh.rbox(hd, Vector3(0.4, 0.22, 0.42), Vector3(0, 0.95, -0.26), DINO, Vector3.ZERO, 0.7, 0.0, 0.0, 0.09)
	ProcMesh.rbox(hd, Vector3(0.33, 0.1, 0.36), Vector3(0, 0.84, -0.22), Color(0.55, 0.15, 0.18))              # boca
	ProcMesh.rbox(hd, Vector3(0.36, 0.1, 0.38), Vector3(0, 0.765, -0.2), belly, Vector3(8, 0, 0))               # queixo
	for i in 4:
		for sx: float in [-1.0, 1.0]:
			ProcMesh.cyl(hd, 0.027, 0.08, Vector3(sx * 0.165, 0.82, -0.4 + 0.09 * float(i)), Color.WHITE, Vector3(180, 0, 0), 0.0)
	for x: float in [-0.08, 0.0, 0.08]:
		ProcMesh.cyl(hd, 0.027, 0.08, Vector3(x, 0.82, -0.455), Color.WHITE, Vector3(180, 0, 0), 0.0)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(hd, 0.022, Vector3(sx * 0.08, 1.03, -0.46), dark)                                      # narinas
		ProcMesh.sphere(hd, 0.085, Vector3(sx * 0.15, 1.12, -0.16), Color(1.0, 0.9, 0.35))
		ProcMesh.sphere(hd, 0.042, Vector3(sx * 0.155, 1.12, -0.228), Color.BLACK)
		ProcMesh.rbox(hd, Vector3(0.2, 0.06, 0.12), Vector3(sx * 0.15, 1.2, -0.18), dark, Vector3(0, 0, sx * 20.0)) # sobrancelha brava
	for i in 3: # crista
		ProcMesh.cyl(hd, 0.05, 0.13, Vector3(0, 1.26 - 0.1 * float(i), 0.12 + 0.12 * float(i)), dark, Vector3(25.0 + 25.0 * float(i), 0, 0), 0.0)
	# capacete de vidro com anel e antena
	ProcMesh.torus(hd, 0.29, 0.4, Vector3(0, 0.6, 0.0), orange, Vector3.ZERO)
	ProcMesh.sphere(hd, 0.56, Vector3(0, 1.0, -0.06), Color(0.65, 0.9, 1.0, 0.16), Vector3(0.95, 0.88, 1.02), 0.05)
	KartVisuals._limb(hd, Vector3(0.25, 1.42, 0.1), Vector3(0.32, 1.68, 0.14), 0.015, STEEL)
	ProcMesh.sphere(hd, 0.05, Vector3(0.32, 1.7, 0.14), Color(1.0, 0.3, 0.2), Vector3.ONE, 0.3, 2.5)
