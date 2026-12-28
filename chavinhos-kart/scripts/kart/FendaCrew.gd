class_name FendaCrew
extends RefCounted
## Segunda leva do elenco "Fenda do Tempo": Vovó Runa, Ugo Pedrada, Faraó-9, Trixie, Capitã Cometa e
## Olaf Barbagelo. Mesmas coordenadas do FendaCast (frente = -Z); cada kart devolve a posição do assento.

const NEON: Color = Color(0.2, 0.95, 1.0)
const GOLD: Color = Color(0.95, 0.74, 0.25)
const STEEL: Color = Color(0.62, 0.68, 0.76)
const BONE: Color = Color(0.95, 0.92, 0.82)
const DARK: Color = Color(0.13, 0.13, 0.15)
const GOO: Color = Color(0.4, 1.0, 0.35)
const FIRE: Color = Color(1.0, 0.6, 0.15)
const ICE: Color = Color(0.72, 0.88, 0.98)

## Roupas e cores do corpo de cada um (o que faltar usa o padrão do KartVisuals).
const LOOKS: Dictionary = {
	"runa": {"shirt": Color(0.36, 0.22, 0.52), "hair": Color(0.93, 0.93, 0.96), "skin": Color(0.95, 0.78, 0.66),
		"pants": Color(0.3, 0.18, 0.44), "shin": Color(0.3, 0.18, 0.44), "shoe": Color(0.4, 0.26, 0.16)},
	"ugo": {"shirt": Color(0.86, 0.54, 0.22), "hair": Color(0.3, 0.17, 0.09), "skin": Color(0.83, 0.58, 0.42),
		"pants": Color(0.83, 0.58, 0.42), "shin": Color(0.83, 0.58, 0.42), "shoe": Color(0.83, 0.58, 0.42),
		"skirt": Color(0.86, 0.54, 0.22), "bare": true, "big": 1.12},
	"farao": {"shirt": Color(0.88, 0.68, 0.24), "hair": Color(0.12, 0.25, 0.6), "skin": Color(0.9, 0.7, 0.26),
		"pants": Color(0.93, 0.92, 0.86), "shin": Color(0.62, 0.68, 0.76), "shoe": Color(0.9, 0.7, 0.26),
		"skirt": Color(0.95, 0.94, 0.88), "nose": Color(0.8, 0.6, 0.2)},
	"cometa": {"shirt": Color(0.94, 0.95, 0.98), "hair": Color(0.95, 0.35, 0.2), "skin": Color(0.62, 0.42, 0.3),
		"pants": Color(0.94, 0.95, 0.98), "shin": Color(0.15, 0.6, 0.75), "shoe": Color(0.15, 0.2, 0.35), "nose": Color(0.55, 0.36, 0.26)},
	"zuzu": {"shirt": Color(0.82, 0.85, 0.92), "hair": Color(0.45, 0.85, 0.35), "skin": Color(0.45, 0.85, 0.35),
		"pants": Color(0.82, 0.85, 0.92), "shin": Color(0.55, 0.3, 0.85), "shoe": Color(0.55, 0.3, 0.85), "nose": Color(0.45, 0.85, 0.35)},
	"kenzo": {"shirt": Color(0.2, 0.2, 0.24), "hair": Color(0.13, 0.13, 0.15), "skin": Color(0.13, 0.13, 0.15),
		"pants": Color(0.2, 0.2, 0.24), "shin": Color(0.75, 0.12, 0.16), "shoe": Color(0.13, 0.13, 0.15), "nose": Color(0.13, 0.13, 0.15)},
	"mamu": {"shirt": Color(0.5, 0.3, 0.19), "hair": Color(0.5, 0.3, 0.19), "skin": Color(0.5, 0.3, 0.19), "big": 1.18,
		"pants": Color(0.5, 0.3, 0.19), "shin": Color(0.5, 0.3, 0.19), "shoe": Color(0.42, 0.25, 0.16), "nose": Color(0.72, 0.5, 0.36)},
	"faisca": {"shirt": Color(0.55, 0.35, 0.8), "hair": Color(1.0, 0.5, 0.15), "skin": Color(0.98, 0.82, 0.7),
		"pants": Color(0.55, 0.35, 0.8), "shin": Color(0.98, 0.9, 0.55), "shoe": Color(0.35, 0.18, 0.5), "skirt": Color(0.42, 0.22, 0.68)},
	"olaf": {"shirt": Color(0.4, 0.26, 0.17), "hair": Color(0.72, 0.88, 0.98), "skin": Color(0.97, 0.8, 0.72),
		"pants": Color(0.27, 0.32, 0.42), "shin": Color(0.86, 0.84, 0.8), "shoe": Color(0.3, 0.18, 0.1), "big": 1.28,
		"nose": Color(0.95, 0.45, 0.4)},
}


static func look(id: String) -> Dictionary:
	return LOOKS.get(id, {}) as Dictionary


## Onde ficam as mãos e os pés em cada kart (completa o _rig do KartVisuals).
static func rig(style: String, r: Dictionary) -> void:
	var seat: Vector3 = r["seat"]
	match style:
		"cauldron":
			r["anchor"] = Vector3(0, 1.2, -0.62)
			r["feet"] = Vector3(0, 0.6, -0.35)
		"stonecar":
			r["ctrl"] = "bar"
			r["gw"] = 0.3
			r["grip"] = seat + Vector3(0, 0.45, -0.5)
			r["anchor"] = Vector3(0, 0.8, -0.75)
			r["feet"] = Vector3(0, 0.78, -0.4)
			r["feet_x"] = 0.24
		"sarcophagus":
			r["anchor"] = Vector3(0, 1.05, -0.7)
			r["feet"] = Vector3(0, 0.6, -0.45)
		"eggshell":
			r["anchor"] = Vector3(0, 0.95, -0.75)
			r["feet"] = Vector3(0, 0.5, -0.4)
		"minijet":
			r["anchor"] = Vector3(0, 0.95, -0.7)
			r["feet"] = Vector3(0, 0.55, -0.45)
		"meadbarrel":
			r["anchor"] = Vector3(0, 1.1, -0.7)
			r["feet"] = Vector3(0, 0.6, -0.45)
		_:
			FendaGang.rig(style, r)


static func kart(style: String, v: KartVisuals, c1: Color, c2: Color) -> Vector3:
	match style:
		"cauldron": return _cauldron(v, c1, c2)
		"stonecar": return _stonecar(v, c1, c2)
		"sarcophagus": return _sarcophagus(v, c1, c2)
		"eggshell": return _eggshell(v, c1, c2)
		"minijet": return _minijet(v, c1, c2)
	return _meadbarrel(v, c1, c2)


static func dress(id: String, d: Node3D, hd: Node3D) -> void:
	match id:
		"runa": _runa(d, hd)
		"ugo": _ugo(d, hd)
		"farao": _farao(d, hd)
		"cometa": _cometa(d, hd)
		"olaf": _olaf(d, hd)
		_: FendaGang.dress(id, d, hd)


## Bocal de turbina apontado para trás, com o fogo aceso, e a fumaça saindo dele.
static func _nozzle(v: KartVisuals, pos: Vector3, radius: float, glow: Color, metal: Color = STEEL) -> void:
	var b: Node3D = v._body
	ProcMesh.cyl(b, radius * 0.8, radius * 2.6, pos, metal, Vector3(90, 0, 0), radius, 0.35, 0.6)
	ProcMesh.torus(b, radius * 0.75, radius * 1.15, pos + Vector3(0, 0, radius * 1.25), metal.darkened(0.3), Vector3(90, 0, 0), 0.7)
	ProcMesh.cyl(b, radius * 0.78, 0.04, pos + Vector3(0, 0, radius * 1.32), glow, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.5)
	v._exhaust_points.append(pos + Vector3(0, 0, radius * 1.3 + 0.15))


static func _axles(b: Node3D, front: float, back: float) -> void:
	for z: float in [front, back]:
		ProcMesh.cyl(b, 0.05, 1.7, Vector3(0, 0.44, z), DARK, Vector3(0, 0, 90))


# ===================================================================== Vovó Runa

## Caldeirão de ferro que flutua, com poção acesa, runas, velas e uma vassoura de leme.
static func _cauldron(v: KartVisuals, iron: Color, goo: Color) -> Vector3:
	v._hover = true
	var b: Node3D = v._body
	ProcMesh.sphere(b, 0.8, Vector3(0, 0.78, 0.1), iron, Vector3(1.0, 0.8, 1.15), 0.4)
	ProcMesh.torus(b, 0.62, 0.8, Vector3(0, 1.22, 0.1), iron.lightened(0.12), Vector3.ZERO, 0.5).scale = Vector3(1.0, 0.9, 1.15)
	ProcMesh.cyl(b, 0.66, 0.05, Vector3(0, 1.17, 0.1), goo, Vector3.ZERO, -1.0, 0.2, 0.0, 1.5).scale = Vector3(1.0, 1.0, 1.15)
	for i in 7: # bolhas da poção
		var a: float = TAU * float(i) / 7.0 + 0.5
		ProcMesh.sphere(b, 0.06 + 0.025 * float(i % 3), Vector3(cos(a) * 0.52, 1.22, 0.1 + sin(a) * 0.62), goo.lightened(0.25), Vector3.ONE, 0.2, 1.8)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.torus(b, 0.13, 0.19, Vector3(sx * 0.84, 1.02, 0.1), GOLD, Vector3(0, 0, 90), 0.8) # alças
		for i in 3: # runas acesas na barriga do caldeirão
			var z: float = -0.4 + 0.45 * float(i)
			var x: float = sx * 0.795 * sqrt(maxf(1.0 - pow((z - 0.1) / 0.92, 2.0), 0.1))
			ProcMesh.rbox(b, Vector3(0.05, 0.26, 0.05), Vector3(x, 0.78, z), goo, Vector3.ZERO, 0.3, 0.0, 2.0)
			ProcMesh.rbox(b, Vector3(0.05, 0.05, 0.16), Vector3(x, 0.83 - 0.05 * float(i % 2), z + 0.05), goo, Vector3(35, 0, 0), 0.3, 0.0, 2.0)
		# velas nos cantos da frente
		var c := Vector3(sx * 0.55, 1.36, -0.55)
		ProcMesh.cyl(b, 0.075, 0.24, c, BONE)
		ProcMesh.sphere(b, 0.05, c + Vector3(0, 0.18, 0), FIRE, Vector3(1, 1.7, 1), 0.2, 2.5)
		ProcMesh.cyl(b, 0.14, 0.03, c + Vector3(0, -0.12, 0), GOLD, Vector3.ZERO, -1.0, 0.3, 0.8)
	# caveirinha de carneiro na frente
	ProcMesh.sphere(b, 0.16, Vector3(0, 0.95, -0.86), BONE, Vector3(1.0, 1.0, 0.8))
	ProcMesh.rbox(b, Vector3(0.14, 0.2, 0.12), Vector3(0, 0.78, -0.92), BONE)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(b, 0.04, Vector3(sx * 0.07, 0.95, -0.98), goo, Vector3.ONE, 0.2, 2.5)
		ProcMesh.torus(b, 0.07, 0.14, Vector3(sx * 0.2, 0.98, -0.84), Color(0.55, 0.45, 0.33), Vector3(0, 0, 90))
	# magia que segura o caldeirão no ar
	for i in 3:
		ProcMesh.torus(b, 0.5 - 0.12 * float(i), 0.58 - 0.12 * float(i), Vector3(0, 0.1 - 0.12 * float(i), 0.1), Color(0.75, 0.4, 1.0)) \
			.material_override = ProcMesh.mat(Color(0.75, 0.4, 1.0), 0.2, 0.0, 2.0)
	# vassoura presa atrás
	var wood := Color(0.42, 0.27, 0.15)
	KartVisuals._limb(b, Vector3(0.2, 0.85, 0.6), Vector3(0.2, 1.0, 1.5), 0.05, wood)
	ProcMesh.cyl(b, 0.3, 0.6, Vector3(0.2, 1.04, 1.75), Color(0.8, 0.62, 0.28), Vector3(-80, 0, 0), 0.08, 1.0)
	ProcMesh.cyl(b, 0.11, 0.12, Vector3(0.2, 1.0, 1.48), Color(0.6, 0.15, 0.3), Vector3(-80, 0, 0))
	v._exhaust_points.append(Vector3(-0.25, 0.75, 1.15))
	ProcMesh.cyl(b, 0.1, 0.35, Vector3(-0.25, 0.75, 0.98), GOLD, Vector3(90, 0, 0), 0.14, 0.3, 0.8)
	return Vector3(0, 0.98, 0.22)


## Capuz de pele azul com galhada, óculos de ouro, tranças brancas e cajado de cristal.
static func _runa(d: Node3D, hd: Node3D) -> void:
	var blue := Color(0.16, 0.24, 0.5)
	var fur := Color(0.88, 0.86, 0.82)
	var hair := Color(0.93, 0.93, 0.96)
	ProcMesh.sphere(hd, 0.33, Vector3(0, 0.93, 0.1), blue, Vector3(1.0, 1.0, 0.95), 0.9)
	for i in 14: # borda de pele em volta do rosto
		var a: float = TAU * float(i) / 14.0
		ProcMesh.sphere(hd, 0.075, Vector3(cos(a) * 0.3, 0.86 + sin(a) * 0.3, -0.09), fur, Vector3(1.0, 1.0, 0.9), 1.0)
	for sx: float in [-1.0, 1.0]:
		var base := Vector3(sx * 0.17, 1.2, 0.08) # galhada
		KartVisuals._limb(hd, base, base + Vector3(sx * 0.16, 0.24, 0.02), 0.032, BONE)
		KartVisuals._limb(hd, base + Vector3(sx * 0.16, 0.24, 0.02), base + Vector3(sx * 0.14, 0.46, -0.04), 0.026, BONE)
		KartVisuals._limb(hd, base + Vector3(sx * 0.09, 0.14, 0.01), base + Vector3(sx * 0.02, 0.32, -0.06), 0.022, BONE)
		KartVisuals._limb(hd, base + Vector3(sx * 0.16, 0.26, 0.02), base + Vector3(sx * 0.3, 0.38, 0.0), 0.022, BONE)
		ProcMesh.torus(hd, 0.075, 0.1, Vector3(sx * 0.105, 0.85, -0.3), GOLD, Vector3(90, 0, 0), 0.8) # óculos
		ProcMesh.rbox(hd, Vector3(0.12, 0.035, 0.04), Vector3(sx * 0.105, 0.965, -0.27), hair, Vector3(0, 0, sx * -8.0))
		ProcMesh.sphere(hd, 0.05, Vector3(sx * 0.16, 0.74, -0.2), Color(0.95, 0.55, 0.5), Vector3(1, 0.8, 0.6)) # bochecha
		for i in 5: # tranças brancas
			var k: float = float(i)
			ProcMesh.sphere(hd, 0.075 - 0.006 * k, Vector3(sx * (0.23 + 0.01 * k), 0.64 - 0.09 * k, -0.16 - 0.03 * k), hair, Vector3(1.0, 0.85, 1.0), 0.9)
		ProcMesh.sphere(hd, 0.05, Vector3(sx * 0.28, 0.2, -0.3), GOO, Vector3.ONE, 0.2, 1.8)
	ProcMesh.rbox(hd, Vector3(0.04, 0.02, 0.03), Vector3(0, 0.86, -0.31), GOLD, Vector3.ZERO, 0.3, 0.8)
	ProcMesh.sphere(hd, 0.065, Vector3(0, 0.77, -0.3), Color(0.95, 0.68, 0.56))
	ProcMesh.rbox(hd, Vector3(0.13, 0.025, 0.03), Vector3(0.01, 0.67, -0.23), Color(0.7, 0.3, 0.3), Vector3(0, 0, 9)) # sorriso maroto
	ProcMesh.sphere(hd, 0.05, Vector3(0, 1.17, -0.12), GOO, Vector3(1, 1.3, 1), 0.2, 2.0)
	# xale e colar de runas
	ProcMesh.cyl(d, 0.43, 0.3, Vector3(0, 0.44, 0.02), blue, Vector3.ZERO, 0.24, 0.95)
	for i in 5:
		var a: float = PI * (0.2 + 0.15 * float(i))
		ProcMesh.sphere(d, 0.045, Vector3(cos(a) * 0.3, 0.42 - 0.08 * sin(a), -0.12 - sin(a) * 0.22), GOO if i % 2 == 0 else GOLD, Vector3.ONE, 0.3, 1.2 if i % 2 == 0 else 0.0)
	# cajado nas costas
	var wood := Color(0.4, 0.25, 0.14)
	KartVisuals._limb(d, Vector3(0.42, -0.1, 0.35), Vector3(0.52, 1.35, 0.42), 0.035, wood)
	KartVisuals._limb(d, Vector3(0.52, 1.35, 0.42), Vector3(0.38, 1.5, 0.4), 0.03, wood)
	ProcMesh.cyl(d, 0.09, 0.2, Vector3(0.52, 1.6, 0.42), Color(0.75, 0.4, 1.0), Vector3.ZERO, 0.0, 0.1, 0.0, 2.2)
	ProcMesh.cyl(d, 0.09, 0.12, Vector3(0.52, 1.44, 0.42), Color(0.75, 0.4, 1.0), Vector3(180, 0, 0), 0.0, 0.1, 0.0, 2.2)


# ===================================================================== Ugo Pedrada

## Laje de pedra sobre toras, rodas de pedra, presas de mamute e um motor a laser atrás.
static func _stonecar(v: KartVisuals, stone: Color, accent: Color) -> Vector3:
	var b: Node3D = v._body
	var wood := Color(0.45, 0.29, 0.16)
	ProcMesh.rbox(b, Vector3(1.15, 0.3, 2.2), Vector3(0, 0.6, 0.02), stone, Vector3.ZERO, 0.95, 0.0, 0.0, 0.12)
	ProcMesh.rbox(b, Vector3(0.85, 0.26, 0.6), Vector3(0, 0.82, -0.82), stone.lightened(0.1), Vector3(-10, 0, 0), 0.95, 0.0, 0.0, 0.1)
	for sx: float in [-1.0, 1.0]: # toras e cordas
		ProcMesh.cyl(b, 0.13, 2.1, Vector3(sx * 0.62, 0.68, 0.0), wood, Vector3(90, 0, 0), -1.0, 0.95)
		for z: float in [-0.7, 0.0, 0.7]:
			ProcMesh.torus(b, 0.11, 0.17, Vector3(sx * 0.62, 0.68, z), Color(0.8, 0.68, 0.45), Vector3(90, 0, 0))
		# presas de mamute na frente
		KartVisuals._limb(b, Vector3(sx * 0.34, 0.66, -1.05), Vector3(sx * 0.46, 0.62, -1.42), 0.085, BONE)
		KartVisuals._limb(b, Vector3(sx * 0.46, 0.62, -1.42), Vector3(sx * 0.42, 0.82, -1.68), 0.06, BONE)
		ProcMesh.cyl(b, 0.055, 0.2, Vector3(sx * 0.37, 0.96, -1.76), BONE, Vector3(-30, 0, sx * 14.0), 0.0)
		# costelas segurando o encosto
		KartVisuals._limb(b, Vector3(sx * 0.42, 0.72, 0.62), Vector3(sx * 0.46, 1.4, 0.72), 0.05, BONE)
	# banco de pele de onça
	ProcMesh.rbox(b, Vector3(0.75, 0.14, 0.65), Vector3(0, 0.83, 0.28), accent, Vector3.ZERO, 1.0)
	ProcMesh.rbox(b, Vector3(0.85, 0.62, 0.14), Vector3(0, 1.18, 0.66), accent, Vector3(-8, 0, 0), 1.0)
	for i in 6:
		ProcMesh.sphere(b, 0.06, Vector3(-0.3 + 0.12 * float(i), 1.05 + 0.14 * float((i * 2) % 3), 0.74), Color(0.3, 0.16, 0.07), Vector3(1.2, 1.0, 0.4))
	# motor a laser: cristal vermelho entre duas pedras, com fios de cipó
	ProcMesh.rbox(b, Vector3(0.8, 0.3, 0.5), Vector3(0, 0.88, 1.05), stone.darkened(0.2), Vector3.ZERO, 0.95)
	ProcMesh.cyl(b, 0.16, 0.42, Vector3(0, 1.2, 1.05), Color(1.0, 0.25, 0.2), Vector3.ZERO, -1.0, 0.1, 0.0, 2.2)
	ProcMesh.rbox(b, Vector3(0.6, 0.14, 0.42), Vector3(0, 1.45, 1.05), stone.darkened(0.1), Vector3.ZERO, 0.95)
	for sx: float in [-1.0, 1.0]:
		KartVisuals._limb(b, Vector3(sx * 0.24, 1.42, 1.05), Vector3(sx * 0.34, 1.0, 1.15), 0.035, Color(0.3, 0.55, 0.2))
		_nozzle(v, Vector3(sx * 0.26, 0.9, 1.4), 0.13, Color(1.0, 0.3, 0.2))
	_axles(b, -0.82, 0.9)
	for sx: float in [-0.9, 0.9]:
		v._wheel(Vector3(sx, 0.44, -0.82), 0.44, 0.34, stone, stone.darkened(0.35), true)
		v._wheel(Vector3(sx, 0.5, 0.9), 0.5, 0.4, stone, stone.darkened(0.35), false)
	return Vector3(0, 0.9, 0.24)


## Cabeleira e barba bagunçadas, osso no cabelo, óculos de inventor e roupa de onça.
static func _ugo(d: Node3D, hd: Node3D) -> void:
	var hair := Color(0.3, 0.17, 0.09)
	for i in 9: # cabelo em tufos
		var a: float = TAU * float(i) / 9.0
		ProcMesh.sphere(hd, 0.14, Vector3(cos(a) * 0.23, 1.06 + 0.05 * float(i % 2), 0.08 + sin(a) * 0.2), hair, Vector3(1.0, 0.9, 1.0), 1.0)
	for i in 5:
		ProcMesh.cyl(hd, 0.09, 0.24, Vector3(-0.2 + 0.1 * float(i), 1.24, 0.06 + 0.04 * float(i % 2)), hair, Vector3(12.0 * float(i % 2), 0, 24.0 - 12.0 * float(i)), 0.0, 1.0)
	for i in 7: # barba
		var a: float = PI * (float(i) / 6.0)
		ProcMesh.sphere(hd, 0.105, Vector3(cos(a) * 0.23, 0.71 - 0.1 * sin(a), -0.1 - 0.17 * sin(a)), hair, Vector3.ONE, 1.0)
	ProcMesh.rbox(hd, Vector3(0.2, 0.05, 0.04), Vector3(0, 0.7, -0.36), Color(0.98, 0.97, 0.92)) # sorriso
	ProcMesh.rbox(hd, Vector3(0.34, 0.07, 0.07), Vector3(0, 0.965, -0.28), hair, Vector3.ZERO, 1.0) # monocelha
	KartVisuals._limb(hd, Vector3(-0.3, 1.24, -0.06), Vector3(0.3, 1.3, -0.06), 0.04, BONE) # osso
	for sx: float in [-1.0, 1.0]:
		for y: float in [-0.045, 0.045]:
			ProcMesh.sphere(hd, 0.055, Vector3(sx * 0.33, 1.27 + sx * 0.03 + y, -0.06), BONE)
		# óculos de solda na testa
		ProcMesh.cyl(hd, 0.105, 0.09, Vector3(sx * 0.12, 1.08, -0.25), Color(0.5, 0.33, 0.18), Vector3(78, 0, 0), -1.0, 0.5, 0.4)
		ProcMesh.cyl(hd, 0.078, 0.1, Vector3(sx * 0.12, 1.083, -0.26), NEON, Vector3(78, 0, 0), -1.0, 0.1, 0.0, 1.2)
	# manchas de onça, alça e colar de dentes
	for i in 7:
		ProcMesh.sphere(d, 0.055, Vector3(-0.22 + 0.075 * float(i), 0.16 + 0.13 * float((i * 2) % 3), -0.21), Color(0.3, 0.16, 0.07), Vector3(1.2, 1.0, 0.4))
	ProcMesh.rbox(d, Vector3(0.34, 0.2, 0.42), Vector3(0.18, 0.55, 0), Color(0.83, 0.58, 0.42)) # ombro de fora
	for i in 5:
		var a: float = PI * (0.18 + 0.16 * float(i))
		ProcMesh.cyl(d, 0.035, 0.12, Vector3(cos(a) * 0.26, 0.5 - 0.1 * sin(a), -0.24), BONE, Vector3(180, 0, 0), 0.0)


# ===================================================================== Faraó-9

## Sarcófago de ouro com faixas azuis, cobra na proa, asas de escaravelho e obeliscos-foguete.
static func _sarcophagus(v: KartVisuals, gold: Color, blue: Color) -> Vector3:
	var b: Node3D = v._body
	var parts: Array[Vector3] = [Vector3(0.8, 0.52, 0.8), Vector3(1.12, 0.6, 1.1), Vector3(0.9, 0.54, 0.75)]
	var zs: Array[float] = [-0.95, -0.05, 0.85]
	for i in 3:
		ProcMesh.rbox(b, parts[i], Vector3(0, 0.76, zs[i]), gold, Vector3.ZERO, 0.28, 0.75, 0.0, 0.16)
	for i in 6: # faixas
		var z: float = -1.2 + 0.42 * float(i)
		var w: float = 0.84 if z < -0.6 else (1.15 if z < 0.5 else 0.93)
		ProcMesh.rbox(b, Vector3(w, 0.2, 0.12), Vector3(0, 0.76, z), blue if i % 2 == 0 else Color(0.1, 0.65, 0.62), Vector3.ZERO, 0.35, 0.3)
	ProcMesh.sphere(b, 0.48, Vector3(0, 1.03, 0.2), DARK, Vector3(0.95, 0.12, 1.15)) # abertura
	ProcMesh.torus(b, 0.4, 0.5, Vector3(0, 1.04, 0.2), blue, Vector3.ZERO, 0.4).scale = Vector3(1.0, 0.7, 1.2)
	# cobra na proa
	var neck: Array[Vector3] = [Vector3(0, 0.95, -1.15), Vector3(0, 1.15, -1.38), Vector3(0, 1.42, -1.36), Vector3(0, 1.58, -1.46)]
	for i in 3:
		KartVisuals._limb(b, neck[i], neck[i + 1], 0.075, gold)
	ProcMesh.sphere(b, 0.21, Vector3(0, 1.4, -1.33), blue, Vector3(1.0, 1.15, 0.3), 0.35)
	ProcMesh.sphere(b, 0.12, Vector3(0, 1.6, -1.5), gold, Vector3(0.9, 0.75, 1.3), 0.3)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(b, 0.03, Vector3(sx * 0.075, 1.64, -1.58), Color(1.0, 0.2, 0.2), Vector3.ONE, 0.2, 2.5)
		for i in 3: # asas de escaravelho
			ProcMesh.rbox(b, Vector3(0.55 - 0.1 * float(i), 0.05, 0.22), Vector3(sx * (0.78 - 0.05 * float(i)), 1.02 + 0.1 * float(i), 0.62 + 0.2 * float(i)),
				[blue, Color(0.1, 0.65, 0.62), gold][i], Vector3(0, sx * -20.0, sx * 24.0), 0.35, 0.4)
		# obelisco-foguete
		var o := Vector3(sx * 0.34, 1.12, 1.12)
		ProcMesh.rbox(b, Vector3(0.22, 0.22, 0.7), o, gold, Vector3.ZERO, 0.3, 0.7)
		ProcMesh.cyl(b, 0.15, 0.2, o + Vector3(0, 0, -0.44), NEON, Vector3(-90, 0, 0), 0.0, 0.2, 0.0, 1.8)
		_nozzle(v, o + Vector3(0, 0, 0.45), 0.13, NEON, gold)
	ProcMesh.sphere(b, 0.13, Vector3(0, 1.08, -0.62), Color(1.0, 0.35, 0.2), Vector3(1, 0.7, 1), 0.2, 1.8) # disco do sol
	_axles(b, -0.88, 0.95)
	for sx: float in [-0.87, 0.87]:
		v._spoked_wheel(Vector3(sx, 0.42, -0.88), 0.42, gold)
		v._wheel(Vector3(sx, 0.48, 0.95), 0.48, 0.4, DARK, gold, false)
	return Vector3(0, 0.9, 0.26)


## Robô de ouro: pano listrado na cabeça, visor aceso, barbicha e colar.
static func _farao(d: Node3D, hd: Node3D) -> void:
	var blue := Color(0.12, 0.25, 0.6)
	ProcMesh.sphere(hd, 0.32, Vector3(0, 0.95, 0.06), GOLD, Vector3(1.0, 0.85, 0.95), 0.3)
	for i in 4: # listras azuis em cima
		ProcMesh.torus(hd, 0.285 - 0.05 * float(i), 0.33 - 0.05 * float(i), Vector3(0, 0.98 + 0.07 * float(i), 0.06), blue)
	ProcMesh.rbox(hd, Vector3(0.6, 0.09, 0.1), Vector3(0, 1.0, -0.22), GOLD, Vector3.ZERO, 0.3, 0.8)
	for sx: float in [-1.0, 1.0]:
		for i in 5: # abas do pano caindo nos ombros
			ProcMesh.rbox(hd, Vector3(0.17 + 0.012 * float(i), 0.1, 0.2), Vector3(sx * (0.3 + 0.012 * float(i)), 0.95 - 0.1 * float(i), -0.02 - 0.01 * float(i)),
				GOLD if i % 2 == 0 else blue, Vector3(0, 0, sx * 6.0), 0.35, 0.4)
		ProcMesh.sphere(hd, 0.062, Vector3(sx * 0.1, 0.86, -0.31), NEON, Vector3(1.2, 0.8, 0.5), 0.1, 2.5) # olhos
		ProcMesh.cyl(hd, 0.05, 0.06, Vector3(sx * 0.27, 0.8, -0.1), STEEL, Vector3(0, 0, 90), -1.0, 0.3, 0.8)    # parafuso
	ProcMesh.rbox(hd, Vector3(0.4, 0.13, 0.08), Vector3(0, 0.86, -0.275), Color(0.06, 0.08, 0.14), Vector3.ZERO, 0.15, 0.3) # visor
	for i in 4: # boca de grade
		ProcMesh.rbox(hd, Vector3(0.025, 0.06, 0.03), Vector3(-0.06 + 0.04 * float(i), 0.68, -0.235), Color(0.06, 0.08, 0.14))
	ProcMesh.cyl(hd, 0.045, 0.24, Vector3(0, 0.5, -0.24), blue, Vector3(8, 0, 0), 0.06) # barbicha
	# cobrinha na testa
	KartVisuals._limb(hd, Vector3(0, 1.02, -0.28), Vector3(0, 1.2, -0.33), 0.035, GOLD)
	ProcMesh.sphere(hd, 0.055, Vector3(0, 1.22, -0.36), GOLD, Vector3(1, 0.8, 1.3), 0.3)
	ProcMesh.sphere(hd, 0.028, Vector3(0, 1.24, -0.42), Color(1.0, 0.2, 0.2), Vector3.ONE, 0.2, 2.5)
	# colar em três faixas, peito com sol e juntas de aço
	for i in 3:
		ProcMesh.cyl(d, 0.42 - 0.06 * float(i), 0.07, Vector3(0, 0.46 + 0.05 * float(i), 0), [blue, Color(0.1, 0.65, 0.62), GOLD][i], Vector3.ZERO, 0.36 - 0.06 * float(i), 0.35, 0.3)
	ProcMesh.cyl(d, 0.1, 0.05, Vector3(0, 0.3, -0.2), Color(1.0, 0.45, 0.15), Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.0)
	ProcMesh.rbox(d, Vector3(0.6, 0.09, 0.42), Vector3(0, 0.1, 0), blue, Vector3.ZERO, 0.4, 0.4)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(d, 0.11, Vector3(sx * 0.31, 0.48, -0.02), STEEL, Vector3.ONE, 0.3)


# ===================================================================== Trixie

## Meia casca de ovo com a borda quebrada, manchinhas, ninho de palha e rodas de madeira.
static func _eggshell(v: KartVisuals, shell: Color, spots: Color) -> Vector3:
	var b: Node3D = v._body
	var center := Vector3(0, 0.98, 0.05)
	var radii := Vector3(0.76, 0.66, 1.2)
	var segs: int = 22
	var rows: int = 6
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var points: Array[PackedVector3Array] = []
	for j in segs + 1:
		var a: float = TAU * float(j % segs) / float(segs)
		var top: float = deg_to_rad(108.0 if j % 2 == 0 else 91.0) # borda em zigue-zague
		var line := PackedVector3Array()
		for i in rows + 1:
			var p: float = top * float(i) / float(rows)
			line.append(Vector3(cos(a) * sin(p), -cos(p), sin(a) * sin(p)))
		points.append(line)
	for j in segs:
		for i in rows:
			var quad: Array[Vector3] = [points[j][i], points[j + 1][i], points[j + 1][i + 1], points[j][i + 1]]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var p: Array[Vector3] = []
				for k: int in tri:
					p.append(quad[k])
				if (p[1] - p[0]).cross(p[2] - p[0]).dot(p[0] + p[1] + p[2]) > 0.0:
					p = [p[0], p[2], p[1]]
				for q in p:
					verts.append(center + q * radii)
					normals.append((q / radii).normalized())
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta("flat", [verts, normals])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = FendaCast.two_sided(shell)
	b.add_child(mi)
	for i in 16: # manchas da casca
		var a: float = 2.4 * float(i)
		var p: float = deg_to_rad(48.0 + 8.0 * float((i * 3) % 6))
		var dir := Vector3(cos(a) * sin(p), -cos(p), sin(a) * sin(p))
		ProcMesh.sphere(b, 0.07 + 0.03 * float(i % 3), center + dir * radii, spots, Vector3(0.9, 0.9, 0.9), 0.8)
	# palha saindo por cima e forrando o fundo
	var straw := Color(0.9, 0.74, 0.35)
	ProcMesh.cyl(b, 0.6, 0.12, Vector3(0, 0.72, 0.1), straw, Vector3.ZERO, -1.0, 1.0).scale = Vector3(1.0, 1.0, 1.4)
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		var at := Vector3(cos(a) * 0.62, 0.98, 0.08 + sin(a) * 0.98)
		KartVisuals._limb(b, at, at + Vector3(cos(a + 0.8) * 0.22, 0.16, sin(a + 0.8) * 0.22), 0.022, straw)
	# florzinha de enfeite, pedaço de casca de para-choque e motorzinho
	ProcMesh.sphere(b, 0.34, Vector3(0, 0.55, -1.2), shell, Vector3(1.3, 0.7, 0.5))
	for i in 5:
		var a: float = TAU * float(i) / 5.0
		ProcMesh.sphere(b, 0.08, Vector3(cos(a) * 0.1, 0.62 + sin(a) * 0.1, -1.4), Color(1.0, 0.5, 0.75), Vector3(1, 1, 0.5))
	ProcMesh.sphere(b, 0.07, Vector3(0, 0.62, -1.43), Color(1.0, 0.85, 0.2))
	ProcMesh.rbox(b, Vector3(0.6, 0.36, 0.4), Vector3(0, 0.78, 1.25), STEEL, Vector3.ZERO, 0.4, 0.5)
	for sx: float in [-1.0, 1.0]:
		_nozzle(v, Vector3(sx * 0.18, 0.84, 1.55), 0.12, Color(1.0, 0.5, 0.8))
	_axles(b, -0.82, 0.92)
	var wood := Color(0.62, 0.42, 0.24)
	for sx: float in [-0.9, 0.9]:
		v._spoked_wheel(Vector3(sx, 0.4, -0.82), 0.4, wood)
		v._wheel(Vector3(sx, 0.46, 0.92), 0.46, 0.38, DARK, Color(1.0, 0.55, 0.78), false)
	return Vector3(0, 0.9, 0.2)


## Filhote de tricerátops: babado colorido, três chifrinhos, olhões e bracinhos no volante.
static func trixie(v: KartVisuals, d: Node3D, hd: Node3D, r: Dictionary) -> void:
	var skin := Color(0.62, 0.5, 0.86)
	var light := Color(0.93, 0.85, 0.98)
	var pink := Color(1.0, 0.55, 0.78)
	var seat: Vector3 = r["seat"]
	var grip: Vector3 = (r["grip"] as Vector3) - seat
	var feet: Vector3 = (r["feet"] as Vector3) - seat
	ProcMesh.sphere(d, 0.36, Vector3(0, 0.24, 0.02), skin, Vector3(1.0, 1.05, 0.9))
	ProcMesh.sphere(d, 0.29, Vector3(0, 0.22, -0.13), light, Vector3(0.9, 1.0, 0.75)) # barriguinha
	var tail: Array[Vector3] = [Vector3(0, 0.12, 0.28), Vector3(0, 0.2, 0.55), Vector3(0.06, 0.4, 0.74), Vector3(0.12, 0.58, 0.8)]
	for i in 3:
		KartVisuals._limb(d, tail[i], tail[i + 1], 0.13 - 0.035 * float(i), skin)
	ProcMesh.torus(d, 0.2, 0.3, Vector3(0, 0.53, 0.0), pink) # lenço
	ProcMesh.sphere(d, 0.07, Vector3(0, 0.5, -0.28), Color(1.0, 0.85, 0.25), Vector3.ONE, 0.3) # guizo
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * 0.17, feet.y + 0.1, feet.z)
		KartVisuals._limb(d, Vector3(sx * 0.18, 0.04, -0.05), foot, 0.12, skin)
		ProcMesh.sphere(d, 0.13, foot, skin, Vector3(1.0, 0.8, 1.2))
		var hand := Vector3(sx * float(r["gw"]), grip.y, grip.z + 0.03)
		var elbow := Vector3(sx * 0.36, 0.33, -0.2)
		var parts: Array[Node3D] = [
			KartVisuals._limb(d, Vector3(sx * 0.28, 0.42, -0.04), elbow, 0.085, skin),
			KartVisuals._limb(d, elbow, hand, 0.075, skin),
			ProcMesh.sphere(d, 0.09, hand, light),
		]
		if sx > 0.0:
			v._arm_r.append_array(parts)
	v._cheer = Node3D.new()
	v._cheer.position = Vector3(0.28, 0.42, -0.04)
	v._cheer.visible = false
	d.add_child(v._cheer)
	KartVisuals._limb(v._cheer, Vector3.ZERO, Vector3(0.18, 0.26, 0), 0.085, skin)
	KartVisuals._limb(v._cheer, Vector3(0.18, 0.26, 0), Vector3(0.14, 0.5, -0.02), 0.075, skin)
	ProcMesh.sphere(v._cheer, 0.1, Vector3(0.14, 0.54, -0.02), light)
	# babado atrás da cabeça, com a borda de bolinhas
	ProcMesh.sphere(hd, 0.5, Vector3(0, 1.08, 0.16), skin.darkened(0.12), Vector3(1.0, 0.9, 0.2))
	ProcMesh.sphere(hd, 0.4, Vector3(0, 1.08, 0.12), pink, Vector3(1.0, 0.9, 0.2))
	for i in 11:
		var a: float = PI * (-0.12 + 1.24 * float(i) / 10.0)
		ProcMesh.sphere(hd, 0.075, Vector3(cos(a) * 0.5, 1.08 + sin(a) * 0.45, 0.16), Color(1.0, 0.86, 0.4))
	# cabeça, bico e bochechas
	ProcMesh.sphere(hd, 0.31, Vector3(0, 0.88, -0.03), skin, Vector3(1.05, 0.95, 1.0))
	ProcMesh.sphere(hd, 0.2, Vector3(0, 0.78, -0.24), light, Vector3(1.0, 0.75, 1.0))
	ProcMesh.cyl(hd, 0.1, 0.16, Vector3(0, 0.79, -0.46), Color(1.0, 0.8, 0.4), Vector3(-105, 0, 0), 0.02)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(hd, 0.11, Vector3(sx * 0.16, 0.95, -0.24), Color.WHITE, Vector3(0.9, 1.1, 0.7), 0.3)
		ProcMesh.sphere(hd, 0.075, Vector3(sx * 0.155, 0.945, -0.295), Color(0.16, 0.1, 0.25), Vector3(0.9, 1.1, 0.6), 0.2)
		ProcMesh.sphere(hd, 0.027, Vector3(sx * 0.155 + 0.025, 0.985, -0.335), Color.WHITE, Vector3.ONE, 0.2, 0.8)
		ProcMesh.sphere(hd, 0.06, Vector3(sx * 0.24, 0.8, -0.22), pink, Vector3(1, 0.7, 0.6))
		ProcMesh.cyl(hd, 0.065, 0.3, Vector3(sx * 0.17, 1.24, -0.16), BONE, Vector3(-28, 0, sx * -10.0), 0.0)
	ProcMesh.cyl(hd, 0.05, 0.15, Vector3(0, 0.95, -0.39), BONE, Vector3(-30, 0, 0), 0.0)
	# lacinho
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(hd, 0.085, Vector3(0.33 + sx * 0.08, 1.4, 0.06), Color(0.25, 0.8, 0.85), Vector3(1.1, 0.8, 0.5))
	ProcMesh.sphere(hd, 0.045, Vector3(0.33, 1.4, 0.03), Color(1.0, 0.86, 0.4))


# ===================================================================== Capitã Cometa

## Mininave que flutua: bico fino, para-brisa de vidro, asas em flecha e duas turbinas.
static func _minijet(v: KartVisuals, white: Color, accent: Color) -> Vector3:
	v._hover = true
	var b: Node3D = v._body
	ProcMesh.sphere(b, 0.6, Vector3(0, 0.7, 0.05), white, Vector3(0.95, 0.62, 2.15), 0.3)
	ProcMesh.cyl(b, 0.3, 0.75, Vector3(0, 0.68, -1.45), accent, Vector3(-90, 0, 0), 0.03, 0.3)
	ProcMesh.torus(b, 0.27, 0.34, Vector3(0, 0.68, -1.08), GOLD, Vector3(90, 0, 0), 0.8)
	ProcMesh.rbox(b, Vector3(0.16, 0.06, 1.5), Vector3(0, 1.05, -0.45), accent, Vector3(-9, 0, 0), 0.3) # faixa
	ProcMesh.sphere(b, 0.46, Vector3(0, 1.05, 0.2), Color(0.1, 0.11, 0.15), Vector3(0.95, 0.12, 1.15)) # cabine
	ProcMesh.torus(b, 0.37, 0.45, Vector3(0, 1.06, 0.2), accent, Vector3.ZERO, 0.3).scale = Vector3(1.0, 0.8, 1.2)
	ProcMesh.sphere(b, 0.4, Vector3(0, 1.08, -0.42), Color(0.5, 0.9, 1.0, 0.35), Vector3(1.0, 0.85, 0.6), 0.05) # para-brisa
	for sx: float in [-1.0, 1.0]:
		# asa em flecha com a ponta acesa
		ProcMesh.rbox(b, Vector3(0.75, 0.08, 0.62), Vector3(sx * 0.78, 0.66, 0.5), white, Vector3(0, sx * -30.0, sx * -6.0), 0.3)
		ProcMesh.rbox(b, Vector3(0.7, 0.09, 0.14), Vector3(sx * 0.7, 0.67, 0.22), accent, Vector3(0, sx * -30.0, sx * -6.0), 0.3)
		ProcMesh.cyl(b, 0.06, 0.6, Vector3(sx * 1.12, 0.64, 0.68), accent, Vector3(90, 0, 0), -1.0, 0.3)
		ProcMesh.sphere(b, 0.07, Vector3(sx * 1.12, 0.64, 0.36), NEON, Vector3.ONE, 0.2, 2.5)
		# aleta de trás e turbina
		ProcMesh.rbox(b, Vector3(0.07, 0.5, 0.42), Vector3(sx * 0.42, 1.18, 1.08), accent, Vector3(-18, 0, sx * -14.0), 0.3)
		_nozzle(v, Vector3(sx * 0.4, 0.74, 1.12), 0.2, NEON)
		ProcMesh.sphere(b, 0.19, Vector3(sx * 0.4, 0.74, 0.88), white, Vector3.ONE, 0.3)
		# esquis de pouso com luz de flutuar
		ProcMesh.sphere(b, 0.2, Vector3(sx * 0.42, 0.32, -0.45), NEON, Vector3(1.0, 0.25, 1.4), 0.2, 2.0)
		ProcMesh.sphere(b, 0.2, Vector3(sx * 0.42, 0.32, 0.6), NEON, Vector3(1.0, 0.25, 1.4), 0.2, 2.0)
	for i in 5: # estrela do capô
		var a: float = TAU * float(i) / 5.0 + PI * 0.5
		ProcMesh.cyl(b, 0.06, 0.16, Vector3(cos(a) * 0.09, 0.99, -0.82 - sin(a) * 0.09), GOLD, Vector3(-90, 0, rad_to_deg(a) - 90.0), 0.0, 0.3, 0.6)
	return Vector3(0, 0.9, 0.22)


## Macacão espacial, capacete aberto com estrela, cabelo de fogo e cachecol ao vento.
static func _cometa(d: Node3D, hd: Node3D) -> void:
	var hair := Color(0.95, 0.35, 0.2)
	var teal := Color(0.15, 0.6, 0.75)
	var white := Color(0.94, 0.95, 0.98)
	ProcMesh.sphere(hd, 0.33, Vector3(0, 0.95, 0.09), white, Vector3(1.0, 0.95, 0.95), 0.25)
	ProcMesh.rbox(hd, Vector3(0.12, 0.08, 0.6), Vector3(0, 1.235, 0.06), teal, Vector3.ZERO, 0.3)
	ProcMesh.sphere(hd, 0.29, Vector3(0, 1.13, -0.12), Color(1.0, 0.75, 0.2, 0.55), Vector3(1.0, 0.45, 0.85), 0.05) # viseira levantada
	for sx: float in [-1.0, 1.0]:
		ProcMesh.cyl(hd, 0.12, 0.09, Vector3(sx * 0.32, 0.88, 0.04), teal, Vector3(0, 0, 90), -1.0, 0.3)
		ProcMesh.sphere(hd, 0.05, Vector3(sx * 0.37, 0.88, 0.04), GOLD, Vector3.ONE, 0.3)
		ProcMesh.sphere(hd, 0.1, Vector3(sx * 0.17, 1.0, -0.19), hair, Vector3(1.3, 0.7, 0.7)) # franja
		ProcMesh.rbox(hd, Vector3(0.1, 0.025, 0.03), Vector3(sx * 0.1, 0.935, -0.275), hair.darkened(0.3), Vector3(0, 0, sx * 10.0))
	ProcMesh.sphere(hd, 0.09, Vector3(0, 1.02, -0.21), hair, Vector3(1.2, 0.7, 0.7))
	KartVisuals._limb(hd, Vector3(0.36, 0.86, 0.02), Vector3(0.12, 0.7, -0.29), 0.014, DARK) # microfone
	ProcMesh.sphere(hd, 0.03, Vector3(0.11, 0.69, -0.3), Color(1.0, 0.3, 0.2), Vector3.ONE, 0.3, 1.5)
	ProcMesh.rbox(hd, Vector3(0.14, 0.03, 0.03), Vector3(-0.02, 0.69, -0.24), Color(0.98, 0.98, 0.98), Vector3(0, 0, -5))
	var pony: Array[Vector3] = [Vector3(0, 0.95, 0.38), Vector3(0, 0.98, 0.58), Vector3(0.03, 0.86, 0.78), Vector3(0.06, 0.92, 0.96)]
	for i in 3: # rabo de cavalo que parece cauda de cometa
		KartVisuals._limb(hd, pony[i], pony[i + 1], 0.11 - 0.03 * float(i), hair if i < 2 else Color(1.0, 0.7, 0.2))
	# gola, cachecol, emblema e mochila a jato
	ProcMesh.torus(d, 0.2, 0.32, Vector3(0, 0.56, 0.0), teal)
	KartVisuals._limb(d, Vector3(-0.15, 0.55, 0.2), Vector3(-0.3, 0.6, 0.55), 0.07, teal)
	KartVisuals._limb(d, Vector3(-0.3, 0.6, 0.55), Vector3(-0.28, 0.5, 0.9), 0.055, teal.lightened(0.15))
	ProcMesh.sphere(d, 0.075, Vector3(0.13, 0.42, -0.19), GOLD, Vector3(1, 1, 0.4), 0.3)
	ProcMesh.rbox(d, Vector3(0.57, 0.08, 0.4), Vector3(0, 0.1, 0), teal, Vector3.ZERO, 0.5)
	ProcMesh.rbox(d, Vector3(0.36, 0.4, 0.16), Vector3(0, 0.3, 0.26), STEEL, Vector3.ZERO, 0.4, 0.4)


# ===================================================================== Olaf Barbagelo

## Barril de hidromel deitado, com torneira na frente, esquis no lugar das rodas dianteiras e escudo atrás.
static func _meadbarrel(v: KartVisuals, wood: Color, accent: Color) -> Vector3:
	var b: Node3D = v._body
	var y: float = 0.84
	ProcMesh.cyl(b, 0.5, 0.75, Vector3(0, y, -0.62), wood, Vector3(-90, 0, 0), 0.42, 0.85) # barrigudo: dois cones
	ProcMesh.cyl(b, 0.6, 0.6, Vector3(0, y, 0.05), wood, Vector3(90, 0, 0), -1.0, 0.85)
	ProcMesh.cyl(b, 0.6, 0.75, Vector3(0, y, 0.7), wood, Vector3(90, 0, 0), 0.48, 0.85)
	for i in 12: # emendas das tábuas
		var a: float = TAU * float(i) / 12.0
		ProcMesh.rbox(b, Vector3(0.03, 0.03, 0.62), Vector3(cos(a) * 0.6, y + sin(a) * 0.6, 0.05), wood.darkened(0.4))
	for h: Vector2 in [Vector2(-0.92, 0.43), Vector2(-0.28, 0.58), Vector2(0.38, 0.61), Vector2(1.0, 0.5)]: # aros de ferro
		ProcMesh.torus(b, h.y - 0.05, h.y + 0.035, Vector3(0, y, h.x), STEEL, Vector3(90, 0, 0), 0.7)
	ProcMesh.cyl(b, 0.38, 0.05, Vector3(0, y, -1.0), wood.lightened(0.15), Vector3(90, 0, 0), -1.0, 0.9)
	# torneira pingando hidromel com espuma
	ProcMesh.cyl(b, 0.06, 0.28, Vector3(0, y - 0.08, -1.14), GOLD, Vector3(90, 0, 0), -1.0, 0.3, 0.8)
	ProcMesh.cyl(b, 0.055, 0.16, Vector3(0, y - 0.16, -1.24), GOLD, Vector3.ZERO, -1.0, 0.3, 0.8)
	ProcMesh.rbox(b, Vector3(0.24, 0.05, 0.05), Vector3(0, y + 0.03, -1.18), accent)
	ProcMesh.sphere(b, 0.07, Vector3(0, y - 0.28, -1.24), Color(1.0, 0.75, 0.2), Vector3(0.8, 1.2, 0.8), 0.2, 0.6)
	# abertura com espuma transbordando
	ProcMesh.sphere(b, 0.46, Vector3(0, y + 0.55, 0.15), Color(0.16, 0.1, 0.06), Vector3(1.0, 0.16, 1.2))
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		ProcMesh.sphere(b, 0.11 + 0.025 * float(i % 3), Vector3(cos(a) * 0.45, y + 0.5, 0.15 + sin(a) * 0.55), Color(1.0, 0.97, 0.88), Vector3(1, 0.8, 1), 0.9)
	# esquis da frente (viram junto com a direção)
	for sx: float in [-1.0, 1.0]:
		var ski := Node3D.new()
		ski.position = Vector3(sx * 0.78, 0.0, -0.75)
		b.add_child(ski)
		ProcMesh.rbox(ski, Vector3(0.24, 0.07, 1.25), Vector3(0, 0.07, 0), accent, Vector3.ZERO, 0.5)
		ProcMesh.rbox(ski, Vector3(0.24, 0.07, 0.4), Vector3(0, 0.18, -0.76), accent, Vector3(38, 0, 0), 0.5)
		ProcMesh.rbox(ski, Vector3(0.08, 0.09, 1.1), Vector3(0, 0.08, 0), Color(0.95, 0.9, 0.75), Vector3.ZERO, 0.5)
		KartVisuals._limb(ski, Vector3(0, 0.1, -0.15), Vector3(-sx * 0.36, 0.6, 0.0), 0.05, STEEL)
		KartVisuals._limb(ski, Vector3(0, 0.1, 0.25), Vector3(-sx * 0.36, 0.6, 0.05), 0.05, STEEL)
		ProcMesh.merge_meshes(ski)
		ski.set_meta("merge_group", true) # vira com a direção: não gruda no corpo
		v._steer_pivots.append(ski)
		_nozzle(v, Vector3(sx * 0.24, y - 0.05, 1.28), 0.13, FIRE)
	# escudo no encosto
	ProcMesh.cyl(b, 0.36, 0.08, Vector3(0, 1.62, 0.78), accent, Vector3(82, 0, 0), -1.0, 0.6)
	ProcMesh.torus(b, 0.31, 0.39, Vector3(0, 1.62, 0.78), STEEL, Vector3(82, 0, 0), 0.8)
	ProcMesh.sphere(b, 0.1, Vector3(0, 1.62, 0.84), GOLD, Vector3.ONE, 0.3)
	KartVisuals._limb(b, Vector3(0, 1.25, 0.72), Vector3(0, 1.6, 0.76), 0.05, wood.darkened(0.3))
	ProcMesh.cyl(b, 0.05, 1.7, Vector3(0, 0.44, 0.95), DARK, Vector3(0, 0, 90))
	v._knobby_wheel(Vector3(-0.9, 0.5, 0.95), 0.5, 0.42)
	v._knobby_wheel(Vector3(0.9, 0.5, 0.95), 0.5, 0.42)
	return Vector3(0, 1.02, 0.24)


## Gigante de barba congelada, gorro de pele com faixa de ferro e uma coxa de peru nas costas.
static func _olaf(d: Node3D, hd: Node3D) -> void:
	var fur := Color(0.34, 0.22, 0.15)
	ProcMesh.sphere(hd, 0.4, Vector3(0, 1.06, 0.05), fur, Vector3(1.0, 0.72, 1.0), 1.0) # gorro
	for i in 14:
		var a: float = TAU * float(i) / 14.0
		ProcMesh.sphere(hd, 0.1, Vector3(cos(a) * 0.36, 1.02, 0.03 + sin(a) * 0.35), fur.lightened(0.15), Vector3(1, 0.9, 1), 1.0)
	ProcMesh.sphere(hd, 0.075, Vector3(0, 1.08, -0.38), NEON, Vector3(1, 1.2, 0.5), 0.2, 2.0)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(hd, 0.12, Vector3(sx * 0.3, 1.36, 0.06), fur, Vector3(1, 1, 0.6), 1.0) # orelhas de urso
		ProcMesh.sphere(hd, 0.07, Vector3(sx * 0.3, 1.36, 0.0), Color(0.75, 0.55, 0.45), Vector3(1, 1, 0.5))
		ProcMesh.rbox(hd, Vector3(0.15, 0.06, 0.07), Vector3(sx * 0.13, 0.94, -0.34), ICE, Vector3(0, 0, sx * 12.0), 0.9)
		ProcMesh.sphere(hd, 0.12, Vector3(sx * 0.13, 0.71, -0.36), ICE, Vector3(1.3, 0.65, 0.7), 0.8)   # bigode
		ProcMesh.sphere(hd, 0.07, Vector3(sx * 0.27, 0.69, -0.33), ICE, Vector3(1.0, 0.7, 0.7), 0.8)
	for row in 4: # barbona em camadas, terminando em pontas de gelo
		var n: int = 6 - row
		for i in n:
			var x: float = (float(i) - float(n - 1) * 0.5) * 0.125
			ProcMesh.sphere(hd, 0.12, Vector3(x, 0.62 - 0.115 * float(row), -0.27 - 0.03 * float(row) + absf(x) * 0.3), ICE if (i + row) % 2 == 0 else ICE.lightened(0.4), Vector3.ONE, 0.6)
	for i in 5:
		var x: float = -0.2 + 0.1 * float(i)
		ProcMesh.cyl(hd, 0.045, 0.26, Vector3(x, 0.22 + absf(x) * 0.8, -0.35), Color(0.6, 0.88, 1.0), Vector3(180, 0, 0), 0.0, 0.1, 0.0, 0.5)
	# colete de pele, cinto e fivela
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(d, 0.2, Vector3(sx * 0.33, 0.52, 0.02), fur.lightened(0.1), Vector3(1.1, 0.8, 1.2), 1.0)
	ProcMesh.sphere(d, 0.36, Vector3(0, 0.2, -0.08), Color(0.4, 0.26, 0.17), Vector3(1.05, 0.85, 0.85)) # barrigão
	ProcMesh.torus(d, 0.33, 0.41, Vector3(0, 0.12, -0.05), Color(0.2, 0.12, 0.07)).scale = Vector3(1.0, 1.0, 0.95)
	ProcMesh.rbox(d, Vector3(0.18, 0.15, 0.06), Vector3(0, 0.12, -0.42), GOLD, Vector3.ZERO, 0.3, 0.8)
	# lanche de viagem
	KartVisuals._limb(d, Vector3(0.3, 0.5, 0.34), Vector3(0.44, 0.95, 0.42), 0.045, BONE)
	ProcMesh.sphere(d, 0.17, Vector3(0.48, 1.08, 0.44), Color(0.65, 0.35, 0.14), Vector3(0.9, 1.3, 0.9), 0.4)
