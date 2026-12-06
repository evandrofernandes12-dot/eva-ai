extends RefCounted
## Armadura completa da FUSÃO (herói + pet nível 100), feita de peças geométricas presas aos ossos,
## como as do documento de armaduras: Fênix (mago, vermelha e ouro), Cavalo Alado (guerreiro, prata e ouro),
## Lobo Negro (arqueiro, aço escuro e pelo) e Urso Branco (lanceiro, branca com cabeças de urso).
## O corpo do herói fica escondido por baixo (fusao.gd); as animações continuam as dele.
## Posições em metros no espaço do esqueleto (Y para cima, frente +Z), a partir da origem de cada osso
## (pose T: braços em ±X). Utilidades (esf, caixa, cone, asa, no_osso) vêm de armaduras.gd.

const ARM := preload("res://scripts/armaduras.gd")

## Cores por classe: [corpo, detalhe, visor/olhos].
const CORES := {
	"mago": [Color(0.72, 0.1, 0.05), Color(0.95, 0.72, 0.25), Color(0.03, 0.02, 0.02)],
	"guerreiro": [Color(0.8, 0.82, 0.86), Color(0.95, 0.74, 0.28), Color(0.03, 0.03, 0.04)],
	"arqueiro": [Color(0.13, 0.13, 0.15), Color(0.62, 0.62, 0.66), Color(0.02, 0.02, 0.03)],
	"lanceiro": [Color(0.86, 0.9, 0.95), Color(0.42, 0.46, 0.52), Color(0.03, 0.03, 0.04)],
}
const CABECA := {"arqueiro": "lobo", "lanceiro": "urso"}   # classe -> cabeça do pet usada como elmo e nos ombros
const GIRO_CABECA := {"lobo": PI / 2.0, "urso": 0.0}      # giro para a cabeça olhar para a frente (+Z)
const NUCA_COR := {"lobo": Color(0.2, 0.2, 0.23), "urso": Color(0.93, 0.93, 0.95)}   # cor da nuca se a cabeça não tiver material
const ELMO_TAM := 0.38     # comprimento da máscara de cabeça (frente-trás, m)
const MASCARA_POS := {"lobo": Vector3(0, -0.03, 0.07), "urso": Vector3(0, 0.06, 0.06)}   # centro da máscara em relação ao osso Head (m)
const OMBRO_TAM := 0.2     # comprimento das cabeças nos ombros (m)
const ASA_COMP := 1.05   # comprimento das penas maiores das asas (m)

static var _cil: CylinderMesh

## Cilindro fechado de raio `r` e comprimento `h`, deitado ao longo do eixo `eixo` (0 = X, 1 = Y, 2 = Z).
static func cil(pai: Node3D, pos: Vector3, r: float, h: float, m: Material, eixo := 1) -> MeshInstance3D:
	if _cil == null:
		_cil = CylinderMesh.new()
		_cil.top_radius = 0.5
		_cil.bottom_radius = 0.5
		_cil.height = 1.0
		_cil.radial_segments = 16
	var rot := Vector3.ZERO
	if eixo == 0:
		rot = Vector3(0, 0, PI / 2.0)
	elif eixo == 2:
		rot = Vector3(PI / 2.0, 0, 0)
	return ARM._mi(pai, _cil, pos, Vector3(r * 2.0, h, r * 2.0), m, rot)

## Cabeça do pet (models/fusao/cabeca_<tipo>.res, comprimento 1) com o centro em `pos` e comprimento `t` (m).
static func cabeca_pet_mesh(tipo: String) -> Mesh:
	return load("res://models/fusao/cabeca_%s.res" % tipo) as Mesh

static func cabeca_pet(pai: Node3D, tipo: String, pos: Vector3, t: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://models/fusao/cabeca_%s.res" % tipo)
	mi.position = pos
	mi.rotation.y = GIRO_CABECA.get(tipo, 0.0)
	mi.scale = Vector3.ONE * t
	pai.add_child(mi)
	return mi

## Cabeça de urso (crânio, orelhas, focinho, nariz e olhos) com o centro em `pos` e tamanho `t` (m).
static func cabeca_urso(pai: Node3D, pos: Vector3, t: float, branco: Material, preto: Material) -> void:
	ARM.esf(pai, pos, Vector3(1.0, 0.92, 0.95) * t, branco)
	for s: float in [-1.0, 1.0]:
		ARM.esf(pai, pos + Vector3(0.36 * s, 0.4, -0.05) * t, Vector3(0.3, 0.3, 0.18) * t, branco)    # orelha
		ARM.esf(pai, pos + Vector3(0.2 * s, 0.1, 0.42) * t, Vector3(0.1, 0.1, 0.06) * t, preto)       # olho
	ARM.esf(pai, pos + Vector3(0, -0.12, 0.45) * t, Vector3(0.48, 0.36, 0.4) * t, branco)              # focinho
	ARM.esf(pai, pos + Vector3(0, -0.04, 0.64) * t, Vector3(0.17, 0.12, 0.1) * t, preto)              # nariz

## Monta a armadura no esqueleto. Devolve as asas (para baterem); as peças ficam em `ARM.pecas`.
## Material das mãos: o corpo do herói fica visível com este material (luvas de metal com dedos).
static func mat_mao(classe: String) -> StandardMaterial3D:
	var c: Array = CORES.get(classe, CORES.guerreiro)
	return ARM.mat(c[1] if classe in ["mago", "guerreiro"] else c[0], 0.9, 0.3)

static func montar(sk: Skeleton3D, classe: String) -> Array:
	var c: Array = CORES.get(classe, CORES.guerreiro)
	var corpo: StandardMaterial3D
	match classe:
		"mago":
			corpo = ARM.mat(c[0], 0.7, 0.32)
		"arqueiro":
			corpo = ARM.mat(c[0], 0.85, 0.32)
		_:
			corpo = ARM.mat(c[0], 0.95, 0.22)
	var det := ARM.mat(c[1], 0.95, 0.28, c[1], 0.1 if classe in ["mago", "guerreiro"] else 0.0)
	var visor := ARM.mat(c[2], 0.6, 0.15)
	var asas: Array = []
	ARM.pecas = []
	# ---- cabeça: elmo com visor escuro ----
	var cab := ARM.no_osso(sk, "Head")
	if cab != null and CABECA.has(classe):   # elmo = cabeça do pet do jogo (recortada de models/pets/*.glb)
		cabeca_pet(cab, CABECA[classe], MASCARA_POS[CABECA[classe]], ELMO_TAM)   # máscara: a cabeça do herói fica dentro
		var mm := cabeca_pet_mesh(CABECA[classe])
		var pelo := ARM.mat(NUCA_COR[CABECA[classe]], 0.0, 0.9)
		var sm := -1   # superfície com mais vértices = o pelo da própria cabeça
		var nv := 0
		for i in (mm.get_surface_count() if mm != null else 0):
			var q: int = mm.surface_get_array_len(i)
			if q > nv and mm.surface_get_material(i) is StandardMaterial3D:
				nv = q
				sm = i
		if sm >= 0 and CABECA[classe] == "lobo":   # urso: branco liso (a textura dele tem partes escuras)
			pelo = (mm.surface_get_material(sm) as StandardMaterial3D).duplicate() as StandardMaterial3D
		ARM.esf(cab, Vector3(0, 0.1, -0.03), Vector3(0.27, 0.29, 0.27), pelo)                         # nuca: a máscara é aberta atrás
	elif cab != null:
		ARM.esf(cab, Vector3(0, 0.1, 0.0), Vector3(0.25, 0.28, 0.27), corpo)
		ARM.esf(cab, Vector3(0, 0.07, 0.07), Vector3(0.19, 0.14, 0.15), visor)
		ARM.esf(cab, Vector3(0, 0.165, 0.1), Vector3(0.21, 0.035, 0.07), det)                         # aba do visor
	var pe := ARM.no_osso(sk, "neck_01")
	if pe != null:
		cil(pe, Vector3(0, 0.04, 0.02), 0.07, 0.12, corpo)
	# ---- tronco ----
	var p3 := ARM.no_osso(sk, "spine_03")
	if p3 != null:
		ARM.esf(p3, Vector3(0, 0.06, 0.0), Vector3(0.42, 0.36, 0.27), corpo)                          # peitoral (arredondado)
		ARM.esf(p3, Vector3(0, 0.07, 0.07), Vector3(0.38, 0.28, 0.24), corpo)                        # peito arredondado
		ARM.anel(p3, Vector3(0, -0.08, 0.01), 0.2, 0.025, det).scale.z *= 0.68                       # friso
	var p2 := ARM.no_osso(sk, "spine_02")
	if p2 != null:
		ARM.esf(p2, Vector3(0, 0.0, 0.015), Vector3(0.33, 0.24, 0.23), corpo)                         # abdômen
		for k in 3:
			ARM.anel(p2, Vector3(0, -0.05 + 0.05 * k, 0.015), 0.16 - absf(k - 1) * 0.008, 0.016, det).scale.z *= 0.72   # faixas
	var pv := ARM.no_osso(sk, "pelvis")
	if pv != null:
		ARM.esf(pv, Vector3(0, 0.03, 0.02), Vector3(0.35, 0.2, 0.25), corpo)                          # quadril
		ARM.anel(pv, Vector3(0, 0.1, 0.02), 0.178, 0.05, det).scale.z *= 0.72                         # cinto
		ARM.esf(pv, Vector3(0, 0.1, 0.15), Vector3(0.07, 0.06, 0.03), det)                            # fivela
	# ---- braços e pernas ----
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		var om := ARM.no_osso(sk, "upperarm_" + lado)
		if om != null:
			ARM.esf(om, Vector3(0.02 * s, 0.035, 0), Vector3(0.21, 0.19, 0.21), corpo)              # ombreira
			ARM.anel(om, Vector3(0.03 * s, 0.0, 0), 0.105, 0.03, det)
			cil(om, Vector3(0.13 * s, 0, 0), 0.055, 0.2, corpo, 0)                                  # braço
		var ab := ARM.no_osso(sk, "lowerarm_" + lado)
		if ab != null:
			ARM.esf(ab, Vector3.ZERO, Vector3(0.12, 0.12, 0.12), det)                                # cotovelo
			cil(ab, Vector3(0.12 * s, 0, 0), 0.06, 0.2, corpo, 0)                                   # antebraço
			ARM.anel(ab, Vector3(0.19 * s, 0, 0), 0.064, 0.025, det, Vector3(0, 0, PI / 2.0))
		var mao := ARM.no_osso(sk, "hand_" + lado)
		if mao != null:
			ARM.anel(mao, Vector3(0.0, 0, 0), 0.055, 0.04, det, Vector3(0, 0, PI / 2.0))               # punho da luva
		var co := ARM.no_osso(sk, "thigh_" + lado)
		if co != null:
			cil(co, Vector3(0, -0.21, 0.01), 0.078, 0.38, corpo)                                    # coxa
		var ca := ARM.no_osso(sk, "calf_" + lado)
		if ca != null:
			ARM.esf(ca, Vector3(0, 0, 0.025), Vector3(0.13, 0.13, 0.13), det)                        # joelho
			cil(ca, Vector3(0, -0.21, 0.01), 0.066, 0.36, corpo)                                    # canela
			ARM.esf(ca, Vector3(0, -0.2, 0.06), Vector3(0.07, 0.28, 0.035), det)                       # placa da canela
		var pd := ARM.no_osso(sk, "foot_" + lado)
		if pd != null:
			ARM.esf(pd, Vector3(0, -0.035, 0.04), Vector3(0.13, 0.11, 0.27), corpo)                    # bota
			ARM.cone(pd, Vector3(0, -0.04, 0.15), 0.045, 0.07, det, Vector3(PI / 2.0, 0, 0))         # bico
	asas = _classe_extra(sk, classe, cab, p3, pv, corpo, det, c)
	for no in ARM.pecas:   # sombra de verdade (penas sem sombra)
		for g in (no as Node).find_children("*", "GeometryInstance3D", true, false):
			var gm := (g as GeometryInstance3D).material_override as StandardMaterial3D
			if gm == null or not gm.vertex_color_use_as_albedo:
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return asas

static func _classe_extra(sk: Skeleton3D, classe: String, cab: Node3D, p3: Node3D, pv: Node3D, corpo: Material, det: Material, c: Array) -> Array:
	var asas: Array = []
	match classe:
		"mago":
			asas = _fenix(cab, p3, pv, corpo, det, c)
		"guerreiro":
			asas = _cavalo(cab, p3, det, c)
		"arqueiro":
			_lobo(sk, p3, pv, det)
		"lanceiro":
			_urso(sk, p3, pv, c)
	return asas

## Asas grandes nas costas (leques de penas), uma de cada lado.
static func _asas(p3: Node3D, c0: Color, c1: Color, brilho: float) -> Array:
	var r: Array = []
	if p3 == null:
		return r
	var mp := ARM.mat_pena(0.5, brilho)
	for s: float in [-1.0, 1.0]:
		var a := ARM.asa(p3, Vector3(0.07 * s, 0.14, -0.15), s, 9, ASA_COMP, 0.14, c0, c1, mp, 35.0, 88.0)
		a.set_meta("lado", s)
		r.append(a)
	return r

## Fênix: crista de ouro, folhas douradas no peito, tabardo vermelho comprido e asas douradas.
static func _fenix(cab: Node3D, p3: Node3D, pv: Node3D, corpo: Material, det: Material, c: Array) -> Array:
	if cab != null:
		ARM.cone(cab, Vector3(0, 0.22, 0.0), 0.045, 0.16, det)                                       # crista
	if p3 != null:
		for s: float in [-1.0, 1.0]:
			ARM.esf(p3, Vector3(0.07 * s, 0.1, 0.19), Vector3(0.13, 0.04, 0.02), det, Vector3(0, 0, 0.5 * s))   # folhas
		ARM.esf(p3, Vector3(0, 0.03, 0.19), Vector3(0.05, 0.07, 0.02), det, Vector3(0, 0, PI / 4.0))            # losango
	if pv != null:
		ARM.caixa(pv, Vector3(0, -0.22, 0.15), Vector3(0.22, 0.44, 0.02), corpo)                     # tabardo da frente
		ARM.caixa(pv, Vector3(0, -0.06, 0.162), Vector3(0.06, 0.08, 0.01), det)
		for s: float in [-1.0, 1.0]:
			ARM.caixa(pv, Vector3(0.17 * s, -0.25, -0.02), Vector3(0.02, 0.5, 0.24), corpo)          # abas dos lados
	return _asas(p3, c[1].lightened(0.35), c[1], 0.25)

## Cavalo Alado: crista e penacho, louros de ouro no peito e asas brancas.
static func _cavalo(cab: Node3D, p3: Node3D, det: Material, c: Array) -> Array:
	if cab != null:
		ARM.cone(cab, Vector3(0, 0.22, 0.0), 0.04, 0.14, det)
		ARM.caixa(cab, Vector3(0, 0.2, -0.04), Vector3(0.025, 0.08, 0.2), det)                       # penacho
	if p3 != null:
		for s: float in [-1.0, 1.0]:
			for k in 3:
				ARM.esf(p3, Vector3((0.04 + 0.045 * k) * s, 0.06 + 0.025 * k, 0.19), Vector3(0.06, 0.025, 0.02), det, Vector3(0, 0, 0.6 * s))   # louros
		ARM.esf(p3, Vector3(0, 0.05, 0.195), Vector3(0.04, 0.06, 0.02), det, Vector3(0, 0, PI / 4.0))
	return _asas(p3, Color(1, 1, 1), Color(0.88, 0.88, 0.9), 0.0)

## Lobo Negro: orelhas no elmo, gola de pelo, tiras em X, cabeça de lobo no cinto, saiote de couro e rabo.
static func _lobo(sk: Skeleton3D, p3: Node3D, pv: Node3D, det: Material) -> void:
	var pelo := ARM.mat(Color(0.75, 0.75, 0.78), 0.0, 0.85)
	var couro := ARM.mat(Color(0.3, 0.24, 0.2), 0.1, 0.7)
	for lado: String in ["l", "r"]:   # cabeças de lobo nos ombros
		var om := ARM.no_osso(sk, "upperarm_" + lado)
		if om != null:
			cabeca_pet(om, "lobo", Vector3(0.03 * (1.0 if lado == "l" else -1.0), 0.1, 0.02), OMBRO_TAM)
	if p3 != null:
		for k in 11:   # gola de pelo em volta do pescoço e dos ombros
			var a := lerpf(-PI * 0.85, PI * 0.85, k / 10.0)
			var d := Vector3(sin(a), 0, cos(a))
			ARM.cone(p3, Vector3(d.x * 0.16, 0.2, d.z * 0.11 + 0.0), 0.04, 0.13, pelo, Vector3(d.z * 1.2, 0, -d.x * 1.2))
		for s: float in [-1.0, 1.0]:
			ARM.caixa(p3, Vector3(0, 0.05, 0.195), Vector3(0.035, 0.36, 0.015), couro, Vector3(0, 0, 0.75 * s))   # tiras em X
	if pv != null:
		ARM.esf(pv, Vector3(0, 0.11, 0.17), Vector3(0.07, 0.06, 0.04), det)                          # cabeça de lobo no cinto
		for s: float in [-1.0, 1.0]:
			ARM.cone(pv, Vector3(0.025 * s, 0.135, 0.17), 0.012, 0.03, det)
		for s: float in [-1.0, 1.0]:
			ARM.caixa(pv, Vector3(0.1 * s, -0.12, 0.13), Vector3(0.12, 0.26, 0.02), couro, Vector3(0.1, 0, 0))   # saiote de couro
		ARM.cone(pv, Vector3(0, -0.02, -0.13), 0.06, 0.4, pelo, Vector3(PI * 0.85, 0, 0))            # rabo de pelo

## Urso Branco: elmo em forma de cabeça de urso, cabeças de urso nos ombros, peitoral com dois rebites,
## urso no cinto e saiote de tiras.
static func _urso(sk: Skeleton3D, p3: Node3D, pv: Node3D, c: Array) -> void:
	var branco := ARM.mat(Color(0.95, 0.96, 0.98), 0.2, 0.45)
	var preto := ARM.mat(Color(0.03, 0.03, 0.04), 0.5, 0.2)
	var cinza := ARM.mat(c[1], 0.95, 0.25)
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		var om := ARM.no_osso(sk, "upperarm_" + lado)
		if om != null:
			cabeca_pet(om, "urso", Vector3(0.03 * s, 0.1, 0.02), OMBRO_TAM)
	if p3 != null:
		ARM.esf(p3, Vector3(0, 0.06, 0.12), Vector3(0.3, 0.24, 0.06), cinza)                         # placa do peito
		for s: float in [-1.0, 1.0]:
			ARM.esf(p3, Vector3(0.08 * s, 0.1, 0.165), Vector3(0.05, 0.05, 0.02), branco)            # rebites
	if pv != null:
		cabeca_urso(pv, Vector3(0, 0.11, 0.17), 0.08, branco, preto)                                 # urso no cinto
		for k in 7:   # saiote de tiras
			var x := lerpf(-0.13, 0.13, k / 6.0)
			ARM.caixa(pv, Vector3(x, -0.13, 0.135), Vector3(0.03, 0.26, 0.015), cinza)
		for s: float in [-1.0, 1.0]:
			ARM.caixa(pv, Vector3(0.17 * s, -0.12, 0.0), Vector3(0.02, 0.24, 0.22), cinza)
