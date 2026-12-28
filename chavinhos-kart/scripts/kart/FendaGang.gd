class_name FendaGang
extends RefCounted
## Terceira leva do elenco "Fenda do Tempo": Zuzu, Kenzo-X, Mamu e Faísca.
## Mesmas regras do FendaCrew (frente = -Z; cada kart devolve a posição do assento). As cores do corpo ficam em FendaCrew.LOOKS.

const NEON: Color = Color(0.2, 0.95, 1.0)
const GOLD: Color = Color(0.95, 0.74, 0.25)
const STEEL: Color = Color(0.62, 0.68, 0.76)
const DARK: Color = Color(0.13, 0.13, 0.15)
const RED: Color = Color(0.9, 0.14, 0.18)
const ICE: Color = Color(0.62, 0.86, 1.0)
const PAPER: Color = Color(0.96, 0.92, 0.8)


## Onde ficam as mãos e os pés em cada kart.
static func rig(style: String, r: Dictionary) -> void:
	match style:
		"saucer":
			r["anchor"] = Vector3(0, 0.95, -0.7)
			r["feet"] = Vector3(0, 0.6, -0.4)
		"katana":
			r["anchor"] = Vector3(0, 0.85, -0.75)
			r["feet"] = Vector3(0, 0.55, -0.45)
		"icesled":
			r["anchor"] = Vector3(0, 1.0, -0.8)
			r["feet"] = Vector3(0, 0.72, -0.45)
		"spellbook":
			r["ctrl"] = "lever"
			r["gw"] = 0.18
			r["anchor"] = Vector3(0, 0.7, -0.75)
			r["feet"] = Vector3(0, 0.76, -0.35)
			r["feet_x"] = 0.24


static func kart(style: String, v: KartVisuals, c1: Color, c2: Color) -> Vector3:
	match style:
		"saucer": return _saucer(v, c1, c2)
		"katana": return _katana(v, c1, c2)
		"icesled": return _icesled(v, c1, c2)
	return _spellbook(v, c1, c2)


static func dress(id: String, d: Node3D, hd: Node3D) -> void:
	match id:
		"zuzu": _zuzu(d, hd)
		"kenzo": _kenzo(d, hd)
		"mamu": _mamu(d, hd)
		"faisca": _faisca(d, hd)


# ===================================================================== Zuzu

## Disco voador: prato de metal, luzes que giram embaixo e um para-brisa de bolha.
static func _saucer(v: KartVisuals, metal: Color, glow: Color) -> Vector3:
	v._hover = true
	var b: Node3D = v._body
	ProcMesh.sphere(b, 1.15, Vector3(0, 0.66, 0.05), metal, Vector3(1.0, 0.24, 1.15), 0.3)
	ProcMesh.torus(b, 0.98, 1.14, Vector3(0, 0.66, 0.05), metal.darkened(0.35), Vector3.ZERO, 0.6).scale = Vector3(1.0, 0.8, 1.15)
	ProcMesh.cyl(b, 0.7, 0.3, Vector3(0, 0.92, 0.12), metal.lightened(0.15), Vector3.ZERO, 0.56, 0.3, 0.4)
	ProcMesh.sphere(b, 0.5, Vector3(0, 1.07, 0.15), DARK, Vector3(0.95, 0.1, 1.05)) # abertura
	ProcMesh.torus(b, 0.45, 0.55, Vector3(0, 1.07, 0.15), glow, Vector3.ZERO, 0.3)
	ProcMesh.sphere(b, 0.44, Vector3(0, 1.08, -0.42), Color(0.7, 0.6, 1.0, 0.32), Vector3(1.0, 0.8, 0.55), 0.05) # para-brisa
	for i in 10: # janelinhas em volta
		var a: float = TAU * float(i) / 10.0
		ProcMesh.sphere(b, 0.085, Vector3(cos(a) * 0.86, 0.85, 0.05 + sin(a) * 0.98), [Color(1.0, 0.85, 0.3), Color(1.0, 0.4, 0.75)][i % 2], Vector3(1, 0.7, 1), 0.2, 1.8)
	v._prop = Node3D.new() # anel de luzes que gira
	v._prop.position = Vector3(0, 0.42, 0.05)
	b.add_child(v._prop)
	for i in 6:
		var a: float = TAU * float(i) / 6.0
		ProcMesh.sphere(v._prop, 0.12, Vector3(cos(a) * 0.72, 0.0, sin(a) * 0.72), glow, Vector3(1, 0.6, 1), 0.2, 2.2)
	ProcMesh.cyl(b, 0.42, 0.26, Vector3(0, 0.34, 0.05), metal.darkened(0.3), Vector3.ZERO, 0.6, 0.4, 0.5)
	ProcMesh.cyl(b, 0.38, 0.05, Vector3(0, 0.2, 0.05), glow, Vector3.ZERO, -1.0, 0.2, 0.0, 2.2) # raio trator
	for sx: float in [-1.0, 1.0]: # faróis e garrinhas na frente
		ProcMesh.sphere(b, 0.12, Vector3(sx * 0.4, 0.74, -1.1), Color(1.0, 0.95, 0.7), Vector3.ONE, 0.2, 1.8)
		KartVisuals._limb(b, Vector3(sx * 0.62, 0.6, -0.95), Vector3(sx * 0.7, 0.5, -1.35), 0.05, STEEL)
		KartVisuals._limb(b, Vector3(sx * 0.7, 0.5, -1.35), Vector3(sx * 0.5, 0.52, -1.52), 0.04, STEEL)
		KartVisuals._limb(b, Vector3(sx * 0.8, 0.95, 0.75), Vector3(sx * 0.95, 1.4, 0.95), 0.035, STEEL) # anteninhas de trás
		ProcMesh.sphere(b, 0.08, Vector3(sx * 0.95, 1.43, 0.95), glow, Vector3.ONE, 0.2, 2.2)
		FendaCrew._nozzle(v, Vector3(sx * 0.35, 0.74, 1.2), 0.15, glow)
	return Vector3(0, 0.92, 0.2)


## Alienzinho verde: três olhos, antenas de bolinha, orelhas de folha e macacão prateado.
static func _zuzu(d: Node3D, hd: Node3D) -> void:
	var green := Color(0.45, 0.85, 0.35)
	ProcMesh.sphere(hd, 0.33, Vector3(0, 0.93, 0.03), green, Vector3(1.15, 0.92, 0.92), 0.5) # cabeçona
	for p: Vector3 in [Vector3(-0.17, 0.88, -0.25), Vector3(0.17, 0.88, -0.25), Vector3(0, 1.06, -0.25)]: # três olhos
		ProcMesh.sphere(hd, 0.11, p, Color.WHITE, Vector3(1, 1.05, 0.7), 0.25)
		ProcMesh.sphere(hd, 0.062, p + Vector3(0, 0, -0.06), Color(0.35, 0.12, 0.55), Vector3(1, 1.1, 0.6), 0.15)
		ProcMesh.sphere(hd, 0.022, p + Vector3(0.025, 0.035, -0.095), Color.WHITE, Vector3.ONE, 0.2, 0.8)
	for sx: float in [-1.0, 1.0]:
		KartVisuals._limb(hd, Vector3(sx * 0.13, 1.2, 0.04), Vector3(sx * 0.24, 1.46, 0.02), 0.026, green.darkened(0.15))
		ProcMesh.sphere(hd, 0.075, Vector3(sx * 0.25, 1.5, 0.02), Color(1.0, 0.4, 0.75), Vector3.ONE, 0.2, 1.4)
		ProcMesh.sphere(hd, 0.14, Vector3(sx * 0.42, 0.93, 0.05), green.lightened(0.1), Vector3(1.4, 0.65, 0.35)).rotation_degrees.z = sx * 22.0
		ProcMesh.sphere(hd, 0.05, Vector3(sx * 0.23, 0.74, -0.2), Color(0.95, 0.6, 0.7), Vector3(1, 0.7, 0.6))
	ProcMesh.sphere(hd, 0.1, Vector3(0, 0.7, -0.235), Color(0.3, 0.08, 0.16), Vector3(1.2, 0.45, 0.4)) # risada
	ProcMesh.rbox(hd, Vector3(0.05, 0.05, 0.03), Vector3(0.04, 0.715, -0.275), Color.WHITE) # dentinho
	ProcMesh.torus(d, 0.18, 0.3, Vector3(0, 0.56, 0.0), Color(0.55, 0.3, 0.85))
	ProcMesh.rbox(d, Vector3(0.57, 0.08, 0.4), Vector3(0, 0.1, 0), Color(0.55, 0.3, 0.85), Vector3.ZERO, 0.4)
	for i in 3: # botões do peito
		ProcMesh.sphere(d, 0.045, Vector3(-0.1 + 0.1 * float(i), 0.34, -0.2), [Color(1.0, 0.3, 0.3), Color(1.0, 0.85, 0.3), NEON][i], Vector3(1, 1, 0.5), 0.2, 1.5)


# ===================================================================== Kenzo-X

## Carro-lâmina: bico de katana, frisos de neon e um portal japonês de aerofólio.
static func _katana(v: KartVisuals, black: Color, red: Color) -> Vector3:
	var b: Node3D = v._body
	ProcMesh.rbox(b, Vector3(0.95, 0.34, 1.9), Vector3(0, 0.56, 0.2), black, Vector3.ZERO, 0.25, 0.4, 0.0, 0.14)
	ProcMesh.sphere(b, 0.5, Vector3(0, 0.66, -0.75), black, Vector3(0.85, 0.42, 1.5), 0.25)
	ProcMesh.rbox(b, Vector3(0.1, 0.2, 1.15), Vector3(0, 0.62, -1.4), STEEL.lightened(0.25), Vector3(6, 0, 0), 0.15, 0.8) # lâmina do bico
	ProcMesh.cyl(b, 0.1, 0.4, Vector3(0, 0.66, -2.05), STEEL.lightened(0.25), Vector3(-90, 0, 0), 0.0, 0.15, 0.8)
	ProcMesh.cyl(b, 0.22, 0.07, Vector3(0, 0.66, -1.02), GOLD, Vector3(90, 0, 0), -1.0, 0.3, 0.8) # guarda da espada
	ProcMesh.sphere(b, 0.46, Vector3(0, 0.78, 0.25), Color(0.05, 0.05, 0.07), Vector3(0.9, 0.12, 1.1)) # cabine
	for sx: float in [-1.0, 1.0]:
		ProcMesh.rbox(b, Vector3(0.05, 0.06, 1.9), Vector3(sx * 0.49, 0.66, 0.2), red, Vector3.ZERO, 0.2, 0.0, 2.2) # friso de neon
		ProcMesh.rbox(b, Vector3(0.24, 0.3, 1.0), Vector3(sx * 0.58, 0.52, 0.12), black.lightened(0.12), Vector3(0, sx * 5.0, 0), 0.25, 0.4)
		for i in 3: # placas de armadura
			ProcMesh.rbox(b, Vector3(0.1, 0.2, 0.3), Vector3(sx * 0.72, 0.56, -0.2 + 0.32 * float(i)), red.darkened(0.25), Vector3(0, 0, sx * 14.0), 0.35, 0.3)
		ProcMesh.sphere(b, 0.09, Vector3(sx * 0.28, 0.74, -1.25), NEON, Vector3(1.4, 0.5, 1), 0.2, 2.2)
		# aerofólio em forma de portal
		ProcMesh.cyl(b, 0.07, 0.95, Vector3(sx * 0.5, 1.12, 1.02), red, Vector3(0, 0, sx * 5.0), -1.0, 0.4)
		ProcMesh.rbox(b, Vector3(0.22, 0.1, 0.24), Vector3(sx * 0.86, 1.66, 1.02), red, Vector3(0, 0, sx * 16.0), 0.4)
		FendaCrew._nozzle(v, Vector3(sx * 0.24, 0.62, 1.32), 0.14, red.lightened(0.2), DARK)
		v._wheel(Vector3(sx * 0.88, 0.42, -0.85), 0.42, 0.34, DARK, red, true)
		v._wheel(Vector3(sx * 0.9, 0.48, 0.95), 0.48, 0.44, DARK, red, false)
	ProcMesh.rbox(b, Vector3(1.6, 0.11, 0.26), Vector3(0, 1.62, 1.02), red, Vector3.ZERO, 0.4)
	ProcMesh.rbox(b, Vector3(1.75, 0.06, 0.32), Vector3(0, 1.71, 1.02), black, Vector3.ZERO, 0.4)
	ProcMesh.rbox(b, Vector3(1.15, 0.09, 0.14), Vector3(0, 1.38, 1.02), red, Vector3.ZERO, 0.4)
	FendaCrew._axles(b, -0.85, 0.95)
	return Vector3(0, 0.82, 0.24)


## Capacete de samurai com lua dourada, máscara com visor aceso, ombreiras e duas espadas nas costas.
static func _kenzo(d: Node3D, hd: Node3D) -> void:
	var red := Color(0.75, 0.12, 0.16)
	ProcMesh.sphere(hd, 0.34, Vector3(0, 0.98, 0.03), red, Vector3(1.0, 0.82, 1.0), 0.3)
	for i in 6: # gomos do capacete
		var arc := Node3D.new()
		arc.position = Vector3(0, 0.98, 0.03)
		arc.rotation.y = PI * float(i) / 6.0
		hd.add_child(arc)
		ProcMesh.torus(arc, 0.325, 0.35, Vector3.ZERO, DARK, Vector3(90, 0, 0), 0.4).scale = Vector3(1, 1, 0.82)
	for i in 3: # aba da nuca, em três lâminas
		for k in 7:
			var a: float = PI * (-0.12 + 1.24 * float(k) / 6.0)
			ProcMesh.rbox(hd, Vector3(0.2, 0.09, 0.05), Vector3(cos(a) * (0.34 + 0.04 * float(i)), 0.88 - 0.085 * float(i), 0.05 + sin(a) * (0.33 + 0.04 * float(i))),
				red if i % 2 == 0 else DARK, Vector3(0, 90.0 - rad_to_deg(a), 0), 0.35, 0.3)
	ProcMesh.rbox(hd, Vector3(0.56, 0.06, 0.16), Vector3(0, 0.99, -0.29), DARK, Vector3(-14, 0, 0), 0.3, 0.4) # pala
	ProcMesh.sphere(hd, 0.07, Vector3(0, 1.1, -0.32), GOLD, Vector3(1, 1, 0.5), 0.25)
	for sx: float in [-1.0, 1.0]:
		var moon: Array[Vector3] = [Vector3(0, 1.12, -0.33), Vector3(sx * 0.17, 1.17, -0.33), Vector3(sx * 0.28, 1.31, -0.32), Vector3(sx * 0.3, 1.48, -0.3)]
		for i in 3: # lua crescente
			KartVisuals._limb(hd, moon[i], moon[i + 1], 0.04 - 0.009 * float(i), GOLD)
		ProcMesh.rbox(hd, Vector3(0.14, 0.05, 0.04), Vector3(sx * 0.11, 0.875, -0.315), RED, Vector3(0, 0, sx * 12.0), 0.1, 0.0, 2.8) # olhos bravos
		ProcMesh.cyl(hd, 0.03, 0.12, Vector3(sx * 0.09, 0.66, -0.3), Color(0.92, 0.9, 0.84), Vector3(0, 0, 0), 0.0) # presas da máscara
		# ombreiras em camadas e espadas
		for i in 3:
			ProcMesh.rbox(d, Vector3(0.26, 0.1, 0.36), Vector3(sx * (0.36 + 0.03 * float(i)), 0.55 - 0.1 * float(i), 0), red if i % 2 == 0 else DARK, Vector3(0, 0, sx * -18.0), 0.35, 0.3)
		KartVisuals._limb(d, Vector3(-sx * 0.24, 0.05, 0.3), Vector3(sx * 0.3, 0.78, 0.34), 0.04, DARK)
		KartVisuals._limb(d, Vector3(sx * 0.33, 0.82, 0.34), Vector3(sx * 0.48, 1.02, 0.35), 0.045, red)
		ProcMesh.sphere(d, 0.075, Vector3(sx * 0.315, 0.8, 0.34), GOLD, Vector3(1, 0.5, 1), 0.3)
	ProcMesh.rbox(hd, Vector3(0.44, 0.13, 0.1), Vector3(0, 0.875, -0.25), Color(0.04, 0.04, 0.06), Vector3.ZERO, 0.15, 0.3) # visor
	ProcMesh.sphere(hd, 0.21, Vector3(0, 0.72, -0.14), DARK, Vector3(1.0, 0.65, 0.9), 0.3) # máscara
	for i in 3: # peitoral
		ProcMesh.rbox(d, Vector3(0.58, 0.13, 0.42), Vector3(0, 0.18 + 0.15 * float(i), 0), DARK if i % 2 == 0 else red, Vector3.ZERO, 0.35, 0.3)
	ProcMesh.cyl(d, 0.075, 0.05, Vector3(0, 0.35, -0.23), NEON, Vector3(90, 0, 0), -1.0, 0.2, 0.0, 2.2)


# ===================================================================== Mamu

## Trenó de gelo com faixas de couro, cristais na frente, banco de lã e rodas cravejadas atrás.
static func _icesled(v: KartVisuals, ice: Color, wood: Color) -> Vector3:
	var b: Node3D = v._body
	ProcMesh.rbox(b, Vector3(1.15, 0.42, 1.95), Vector3(0, 0.62, 0.05), ice, Vector3.ZERO, 0.12, 0.1, 0.15, 0.16)
	ProcMesh.rbox(b, Vector3(0.95, 0.4, 0.6), Vector3(0, 0.78, -0.88), ice.lightened(0.25), Vector3(-14, 0, 0), 0.12, 0.1, 0.15, 0.14)
	for z: float in [-0.45, 0.55]: # faixas de couro
		ProcMesh.rbox(b, Vector3(1.2, 0.47, 0.13), Vector3(0, 0.62, z), wood)
		ProcMesh.rbox(b, Vector3(0.18, 0.12, 0.16), Vector3(0, 0.84, z), GOLD, Vector3.ZERO, 0.3, 0.8)
	for i in 5: # coroa de cristais no bico
		var x: float = -0.4 + 0.2 * float(i)
		ProcMesh.cyl(b, 0.1, 0.62 - absf(x) * 0.6, Vector3(x, 0.82, -1.24), ice.lightened(0.35), Vector3(-62, x * -45.0, 0), 0.0, 0.08, 0.0, 0.45)
	# banco de lã
	ProcMesh.rbox(b, Vector3(0.95, 0.75, 0.2), Vector3(0, 1.25, 0.72), wood, Vector3(-8, 0, 0))
	for i in 9:
		ProcMesh.sphere(b, 0.15, Vector3(-0.44 + 0.11 * float(i), 1.6 - 0.05 * absf(float(i) - 4.0), 0.72), Color(0.97, 0.96, 0.93), Vector3.ONE, 1.0)
	for sx: float in [-1.0, 1.0]:
		var ski := Node3D.new() # patins de osso (viram junto com a direção)
		ski.position = Vector3(sx * 0.76, 0.0, -0.72)
		b.add_child(ski)
		KartVisuals._limb(ski, Vector3(0, 0.09, 0.55), Vector3(0, 0.09, -0.5), 0.085, FendaCrew.BONE)
		KartVisuals._limb(ski, Vector3(0, 0.09, -0.5), Vector3(0, 0.26, -0.82), 0.075, FendaCrew.BONE)
		KartVisuals._limb(ski, Vector3(0, 0.26, -0.82), Vector3(0, 0.52, -0.9), 0.055, FendaCrew.BONE)
		KartVisuals._limb(ski, Vector3(0, 0.1, -0.2), Vector3(-sx * 0.26, 0.52, -0.05), 0.055, wood)
		KartVisuals._limb(ski, Vector3(0, 0.1, 0.3), Vector3(-sx * 0.26, 0.52, 0.12), 0.055, wood)
		ProcMesh.merge_meshes(ski)
		ski.set_meta("merge_group", true)
		v._steer_pivots.append(ski)
		# lanterna e turbina de vapor
		KartVisuals._limb(b, Vector3(sx * 0.52, 0.85, 0.72), Vector3(sx * 0.62, 1.75, 0.78), 0.035, wood)
		ProcMesh.sphere(b, 0.11, Vector3(sx * 0.62, 1.8, 0.78), FendaCrew.FIRE, Vector3(1, 1.2, 1), 0.2, 2.2)
		FendaCrew._nozzle(v, Vector3(sx * 0.3, 0.74, 1.25), 0.16, ICE)
		v._knobby_wheel(Vector3(sx * 0.92, 0.5, 0.88), 0.5, 0.42)
	ProcMesh.cyl(b, 0.05, 1.7, Vector3(0, 0.46, 0.88), DARK, Vector3(0, 0, 90))
	return Vector3(0, 0.98, 0.22)


## Mamute peluda: tromba, presas, orelhas, topete e cachecol de tricô.
static func _mamu(d: Node3D, hd: Node3D) -> void:
	var fur := Color(0.5, 0.3, 0.19)
	var light := Color(0.72, 0.5, 0.36)
	var scarf: Array[Color] = [Color(0.95, 0.35, 0.5), Color(0.98, 0.95, 0.9)]
	ProcMesh.sphere(hd, 0.36, Vector3(0, 0.95, 0.06), fur, Vector3(1.0, 0.95, 0.95), 1.0)
	for i in 11: # topete e franja de pelo
		var a: float = TAU * float(i) / 11.0
		ProcMesh.sphere(hd, 0.13, Vector3(cos(a) * 0.17, 1.27 + 0.05 * float(i % 2), 0.02 + sin(a) * 0.15), fur.darkened(0.18), Vector3(1, 1.1, 1), 1.0)
	for i in 3:
		ProcMesh.cyl(hd, 0.09, 0.26, Vector3(-0.1 + 0.1 * float(i), 1.15, -0.27), fur.darkened(0.18), Vector3(165, 0, 14.0 * float(i - 1)), 0.0, 1.0)
	var trunk: Array[Vector3] = [Vector3(0, 0.8, -0.32), Vector3(0, 0.62, -0.5), Vector3(0, 0.5, -0.66), Vector3(0.05, 0.54, -0.83), Vector3(0.08, 0.7, -0.92)]
	for i in 4:
		KartVisuals._limb(hd, trunk[i], trunk[i + 1], 0.12 - 0.017 * float(i), light)
	ProcMesh.sphere(hd, 0.055, trunk[4] + Vector3(0, 0.05, -0.01), Color(0.95, 0.65, 0.65))
	for sx: float in [-1.0, 1.0]:
		var tusk: Array[Vector3] = [Vector3(sx * 0.17, 0.72, -0.28), Vector3(sx * 0.27, 0.56, -0.46), Vector3(sx * 0.29, 0.58, -0.66), Vector3(sx * 0.22, 0.72, -0.78)]
		for i in 3:
			KartVisuals._limb(hd, tusk[i], tusk[i + 1], 0.055 - 0.013 * float(i), FendaCrew.BONE)
		ProcMesh.sphere(hd, 0.25, Vector3(sx * 0.42, 0.93, 0.08), fur, Vector3(0.75, 1.0, 0.3), 1.0) # orelhas
		ProcMesh.sphere(hd, 0.17, Vector3(sx * 0.42, 0.91, 0.02), Color(0.92, 0.62, 0.58), Vector3(0.75, 1.0, 0.25))
		ProcMesh.sphere(hd, 0.09, Vector3(sx * 0.13, 0.93, -0.3), Color.WHITE, Vector3(0.9, 1.1, 0.6), 0.25)
		ProcMesh.sphere(hd, 0.058, Vector3(sx * 0.125, 0.925, -0.345), Color(0.14, 0.08, 0.06), Vector3(0.9, 1.1, 0.6), 0.15)
		ProcMesh.sphere(hd, 0.02, Vector3(sx * 0.125 + 0.02, 0.955, -0.378), Color.WHITE, Vector3.ONE, 0.2, 0.8)
		ProcMesh.sphere(hd, 0.055, Vector3(sx * 0.25, 0.82, -0.23), Color(0.95, 0.55, 0.5), Vector3(1, 0.7, 0.6))
		ProcMesh.sphere(d, 0.2, Vector3(sx * 0.33, 0.48, 0.02), fur, Vector3(1.0, 1.0, 1.1), 1.0)
	ProcMesh.sphere(d, 0.4, Vector3(0, 0.24, -0.03), fur, Vector3(1.0, 0.95, 0.9), 1.0)
	ProcMesh.sphere(d, 0.29, Vector3(0, 0.24, -0.17), light, Vector3(1.0, 1.0, 0.8), 1.0) # barriga
	for i in 12: # cachecol listrado
		var a: float = TAU * float(i) / 12.0
		ProcMesh.sphere(d, 0.095, Vector3(cos(a) * 0.29, 0.58, sin(a) * 0.27), scarf[i % 2], Vector3.ONE, 1.0)
	for i in 4:
		ProcMesh.sphere(d, 0.085, Vector3(0.27 + 0.03 * float(i), 0.52 - 0.02 * float(i), 0.32 + 0.14 * float(i)), scarf[i % 2], Vector3(1.2, 0.8, 1), 1.0)


# ===================================================================== Faísca

## Livro de magia voador, aberto: capa, páginas curvas, fita marcadora, pena e potes de estrela como turbina.
static func _spellbook(v: KartVisuals, cover: Color, gold: Color) -> Vector3:
	v._hover = true
	var b: Node3D = v._body
	ProcMesh.rbox(b, Vector3(0.24, 0.14, 2.3), Vector3(0, 0.42, 0), cover.darkened(0.2)) # lombada
	for sx: float in [-1.0, 1.0]:
		var side := Node3D.new()
		side.position = Vector3(sx * 0.08, 0.44, 0)
		side.rotation_degrees.z = sx * 13.0
		b.add_child(side)
		ProcMesh.rbox(side, Vector3(1.08, 0.08, 2.35), Vector3(sx * 0.54, 0.0, 0), cover, Vector3.ZERO, 0.6)
		for i in 3: # maço de páginas
			ProcMesh.rbox(side, Vector3(0.98 - 0.05 * float(i), 0.07, 2.14 - 0.05 * float(i)), Vector3(sx * 0.5, 0.075 + 0.065 * float(i), 0), PAPER.darkened(0.06 * float(i % 2)), Vector3.ZERO, 0.95)
		for i in 6: # linhas escritas, acesas
			ProcMesh.rbox(side, Vector3(0.62 - 0.12 * float(i % 3), 0.02, 0.05), Vector3(sx * 0.5, 0.245, -0.9 + 0.22 * float(i)), Color(0.65, 0.4, 1.0), Vector3.ZERO, 0.3, 0.0, 1.6)
		for z: float in [-1.08, 1.08]: # cantoneiras
			ProcMesh.rbox(side, Vector3(0.24, 0.12, 0.24), Vector3(sx * 0.98, 0.01, z), gold, Vector3(0, 45, 0), 0.3, 0.8)
		# pote de poeira de estrela
		ProcMesh.cyl(b, 0.17, 0.42, Vector3(sx * 0.4, 0.78, 1.12), Color(0.6, 0.85, 1.0, 0.4), Vector3(90, 0, 0), -1.0, 0.05)
		ProcMesh.sphere(b, 0.12, Vector3(sx * 0.4, 0.78, 1.1), Color(1.0, 0.75, 0.3), Vector3(1, 1, 1.4), 0.2, 2.2)
		FendaCrew._nozzle(v, Vector3(sx * 0.4, 0.78, 1.42), 0.14, Color(1.0, 0.55, 0.9), gold)
		ProcMesh.sphere(b, 0.18, Vector3(sx * 0.55, 0.25, -0.55), Color(0.65, 0.4, 1.0), Vector3(1.3, 0.25, 1.3), 0.2, 2.0)
		ProcMesh.sphere(b, 0.18, Vector3(sx * 0.55, 0.25, 0.6), Color(0.65, 0.4, 1.0), Vector3(1.3, 0.25, 1.3), 0.2, 2.0)
	# almofada
	ProcMesh.sphere(b, 0.46, Vector3(0, 0.74, 0.25), Color(0.9, 0.3, 0.45), Vector3(1.0, 0.36, 0.95), 0.9)
	# fita marcadora saindo na frente e estrela no bico
	KartVisuals._limb(b, Vector3(0, 0.5, -1.1), Vector3(0.05, 0.42, -1.5), 0.05, Color(0.9, 0.3, 0.45))
	KartVisuals._limb(b, Vector3(0.05, 0.42, -1.5), Vector3(-0.04, 0.3, -1.75), 0.045, Color(0.9, 0.3, 0.45))
	_star(b, Vector3(0, 0.72, -1.22), 0.2, gold)
	# pena gigante no tinteiro
	ProcMesh.cyl(b, 0.15, 0.2, Vector3(0.78, 0.85, 0.72), Color(0.12, 0.12, 0.3), Vector3.ZERO, 0.11, 0.2)
	KartVisuals._limb(b, Vector3(0.78, 0.9, 0.72), Vector3(0.95, 1.75, 0.98), 0.022, PAPER)
	ProcMesh.sphere(b, 0.32, Vector3(0.9, 1.5, 0.9), Color(0.3, 0.8, 0.85), Vector3(0.35, 1.15, 0.14), 0.8).rotation_degrees = Vector3(17, 0, -11)
	return Vector3(0, 0.95, 0.22)


## Estrela de cinco pontas, de frente para -Z.
static func _star(parent: Node3D, pos: Vector3, r: float, color: Color) -> void:
	ProcMesh.sphere(parent, r * 0.5, pos, color, Vector3(1, 1, 0.5), 0.3, 1.0)
	for i in 5:
		var a: float = TAU * float(i) / 5.0 + PI * 0.5
		ProcMesh.cyl(parent, r * 0.36, r * 0.9, pos + Vector3(cos(a), sin(a), 0) * r * 0.62, color, Vector3(0, 0, rad_to_deg(a) - 90.0), 0.0, 0.3, 0.0, 1.0)


## Aprendiz de maga: chapéu torto de estrelas, cachos laranja, capa e um dragãozinho no ombro.
static func _faisca(d: Node3D, hd: Node3D) -> void:
	var violet := Color(0.42, 0.22, 0.68)
	var hair := Color(1.0, 0.5, 0.15)
	var gold := Color(1.0, 0.82, 0.3)
	for sx: float in [-1.0, 1.0]:
		for i in 5: # cachos
			ProcMesh.sphere(hd, 0.125 - 0.008 * float(i), Vector3(sx * (0.27 + 0.025 * float(i % 2)), 0.93 - 0.115 * float(i), 0.06 - 0.02 * float(i)), hair, Vector3.ONE, 0.8)
		ProcMesh.sphere(hd, 0.1, Vector3(sx * 0.14, 1.03, -0.2), hair, Vector3(1.3, 0.7, 0.8), 0.8)
		ProcMesh.sphere(hd, 0.045, Vector3(sx * 0.17, 0.75, -0.21), Color(0.95, 0.5, 0.45), Vector3(1, 0.7, 0.6))
		ProcMesh.rbox(hd, Vector3(0.1, 0.025, 0.03), Vector3(sx * 0.1, 0.935, -0.27), hair.darkened(0.3), Vector3(0, 0, sx * -10.0))
	ProcMesh.rbox(hd, Vector3(0.14, 0.035, 0.03), Vector3(0, 0.69, -0.235), Color.WHITE)
	# chapéu em três partes, com a ponta caída
	ProcMesh.cyl(hd, 0.52, 0.05, Vector3(0, 1.08, 0.02), violet, Vector3(-5, 0, 4), -1.0, 0.8)
	ProcMesh.torus(hd, 0.27, 0.35, Vector3(0, 1.12, 0.02), gold, Vector3.ZERO, 0.5)
	ProcMesh.cyl(hd, 0.31, 0.32, Vector3(0, 1.25, 0.03), violet, Vector3.ZERO, 0.21, 0.8)
	ProcMesh.cyl(hd, 0.21, 0.28, Vector3(0.05, 1.5, 0.06), violet, Vector3(8, 0, -20), 0.12, 0.8)
	ProcMesh.cyl(hd, 0.125, 0.3, Vector3(0.21, 1.65, 0.12), violet, Vector3(10, 0, -68), 0.02, 0.8)
	_star(hd, Vector3(0.37, 1.68, 0.14), 0.1, gold)
	_star(hd, Vector3(0, 1.26, -0.27), 0.11, gold)
	# capa e broche
	ProcMesh.cyl(d, 0.44, 0.5, Vector3(0, 0.32, 0.09), violet, Vector3.ZERO, 0.24, 0.9)
	ProcMesh.torus(d, 0.18, 0.29, Vector3(0, 0.57, 0.0), gold, Vector3.ZERO, 0.4)
	_star(d, Vector3(0, 0.47, -0.27), 0.085, gold)
	# dragãozinho de estimação
	var green := Color(0.25, 0.75, 0.55)
	var p := Vector3(-0.42, 0.72, 0.08)
	ProcMesh.sphere(d, 0.12, p, green, Vector3(0.9, 1.1, 1.1))
	ProcMesh.sphere(d, 0.1, p + Vector3(0, 0.17, -0.07), green)
	ProcMesh.sphere(d, 0.06, p + Vector3(0, 0.15, -0.16), green.lightened(0.2))
	for sx: float in [-1.0, 1.0]:
		ProcMesh.sphere(d, 0.03, p + Vector3(sx * 0.055, 0.21, -0.14), Color(1.0, 0.85, 0.2), Vector3.ONE, 0.2, 1.0)
		ProcMesh.cyl(d, 0.025, 0.09, p + Vector3(sx * 0.05, 0.28, -0.04), PAPER, Vector3(20, 0, 0), 0.0)
		ProcMesh.sphere(d, 0.12, p + Vector3(sx * 0.13, 0.08, 0.08), green.lightened(0.25), Vector3(0.9, 0.7, 0.15))
	KartVisuals._limb(d, p + Vector3(0, -0.05, 0.1), p + Vector3(-0.05, -0.12, 0.3), 0.035, green)
