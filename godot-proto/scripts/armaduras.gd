extends RefCounted
## Armaduras feitas por código, presas aos ossos:
## - `pet(...)`: armadura do pet lendário (nível 100), em azul-real escuro e ouro velho (cores do lendário).
##   Cavalo alado: placas com asas gravadas + coroa de louros. Urso: couro com placas e pontas nos ombros +
##   coroa de ferro de rei bárbaro. Lobo: cota de malha com a lua + diadema lunar com pedra azul.
##   Fênix: penas de metal douradas + coroa de chamas com rubi.
## - `heroi(...)`: armadura da FUSÃO herói + pet (scripts/fusao.gd), uma por classe.
## As peças são escritas no espaço do esqueleto (Y para cima, frente em +Z nos heróis), em metros: `no_osso`
## cria um nó no osso que desfaz a rotação de descanso dele, então a peça acompanha o osso na animação.

const AZUL := Color(0.05, 0.1, 0.32)     # azul-real escuro do lendário (um pouco mais claro que Niveis.TURQUESA, senão vira preto)
const OURO := Color(0.78, 0.58, 0.22)    # ouro velho

# ---------- utilidades ----------
static func mat(cor: Color, metal := 0.9, rug := 0.3, emis := Color.BLACK, energia := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = rug
	m.metallic_specular = 0.7
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = energia
	return m

static func mat_pena(metal := 0.6, energia := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = metal
	m.roughness = 0.35
	if energia > 0.0:   # brilha com a própria cor (penas de fogo)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.45, 0.1)
		m.emission_energy_multiplier = energia
	return m

static func _mi(pai: Node3D, malha: Mesh, pos: Vector3, esc: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = esc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi

static var pecas: Array = []   # nós presos aos ossos na última montagem (para tirar depois)
static var _esf: SphereMesh
static var _cubo: BoxMesh
static var _cone: CylinderMesh
static var _cil: CylinderMesh

static func esf(pai: Node3D, pos: Vector3, esc: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	if _esf == null:
		_esf = SphereMesh.new()
		_esf.radius = 0.5
		_esf.height = 1.0
		_esf.radial_segments = 20
		_esf.rings = 10
	return _mi(pai, _esf, pos, esc, m, rot)

static func caixa(pai: Node3D, pos: Vector3, esc: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	if _cubo == null:
		_cubo = BoxMesh.new()
	return _mi(pai, _cubo, pos, esc, m, rot)

## Cone de altura `alt` com a base em `pos` apontando para +Y local (gire com `rot`).
static func cone(pai: Node3D, pos: Vector3, raio: float, alt: float, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	if _cone == null:
		_cone = CylinderMesh.new()
		_cone.top_radius = 0.0
		_cone.bottom_radius = 0.5
		_cone.height = 1.0
		_cone.radial_segments = 10
	var piv := Node3D.new()
	piv.position = pos
	piv.rotation = rot
	pai.add_child(piv)
	return _mi(piv, _cone, Vector3(0, alt * 0.5, 0), Vector3(raio * 2.0, alt, raio * 2.0), m)

static func anel(pai: Node3D, pos: Vector3, raio: float, alt: float, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	if _cil == null:
		_cil = CylinderMesh.new()
		_cil.top_radius = 0.5
		_cil.bottom_radius = 0.5
		_cil.height = 1.0
		_cil.radial_segments = 20
		_cil.cap_top = false
		_cil.cap_bottom = false
	var mi := _mi(pai, _cil, pos, Vector3(raio * 2.0, alt, raio * 2.0), m, rot)
	if m is BaseMaterial3D:
		var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		d.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = d
	return mi

## Nó preso ao osso, com os eixos do esqueleto e em metros (`f` = metros por unidade do esqueleto).
static func no_osso(sk: Skeleton3D, osso: String, f := 1.0) -> Node3D:
	var i := sk.find_bone(osso)
	if i < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = osso
	ba.name = "Arm_" + osso
	sk.add_child(ba)
	pecas.append(ba)
	var n := Node3D.new()
	n.transform = Transform3D(sk.get_bone_global_rest(i).basis.inverse() * Basis.from_scale(Vector3.ONE / f), Vector3.ZERO)
	ba.add_child(n)
	return n

## Leque de penas (asa): `n` penas saindo de `pos`, no plano XY (frente/trás = Z), abrindo para o lado `lado`.
static func asa(pai: Node3D, pos: Vector3, lado: float, n: int, comp: float, larg: float, c0: Color, c1: Color, m: Material, ang0 := 10.0, ang1 := 75.0) -> Node3D:
	var piv := Node3D.new()
	piv.position = pos
	pai.add_child(piv)
	for k in n:
		var t := float(k) / maxf(1.0, n - 1.0)
		var a := deg_to_rad(lerpf(ang0, ang1, t))
		var mi := MeshInstance3D.new()
		mi.mesh = Pet.pena(comp * lerpf(1.0, 0.62, t), larg, c0, c1)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# a pena nasce em +X no plano XZ: deita no plano XY (gira em X) e abre para cima pelo ângulo
		var b := Basis(Vector3.FORWARD, a * lado) * Basis(Vector3.RIGHT, PI / 2.0)
		if lado < 0.0:
			b = Basis(Vector3.UP, PI) * Basis(Vector3.FORWARD, -a * lado) * Basis(Vector3.RIGHT, PI / 2.0)
		mi.basis = b
		mi.position = Vector3(0, 0, -0.004 * k)
		piv.add_child(mi)
	return piv

# ---------- armadura do pet lendário ----------
## Monta a armadura no `corpo` do pet. `modelo` é o .glb (ou null no corpo de código).
static func pet(tipo: String, corpo: Node3D, modelo: Node3D) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ArmaduraLendaria"
	corpo.add_child(raiz)
	pecas = []
	var sk: Skeleton3D = Fit.find_node_of(modelo, "Skeleton3D") as Skeleton3D if modelo != null else null
	var f := 1.0
	if sk != null:
		f = sk.global_transform.basis.get_scale().x / maxf(0.0001, corpo.global_transform.basis.get_scale().x)
	var azul := mat(AZUL, 0.85, 0.3)
	var ouro := mat(OURO, 1.0, 0.25, OURO, 0.15)
	match tipo:
		"urso":   # posições no corpo do pet (metros com o pet em tamanho 1), a partir do osso do peito
			if sk == null:
				return raiz
			var couro := mat(Color(0.32, 0.2, 0.12), 0.0, 0.8)
			var peito := no_osso(sk, "RigChest_013", f)
			if peito != null:
				esf(peito, Vector3(0, -0.02, 0.12), Vector3(0.6, 0.44, 0.85), couro)        # couro reforçado nas costas
				for k in 3:   # placas sobre o couro
					esf(peito, Vector3(0, 0.17, -0.12 + 0.2 * k), Vector3(0.36, 0.1, 0.18), azul)
				esf(peito, Vector3(0, -0.3, 0.6), Vector3(0.42, 0.44, 0.16), azul)           # placa do peito (na frente)
				caixa(peito, Vector3(0, -0.3, 0.68), Vector3(0.05, 0.34, 0.02), ouro)        # friso
				for s: float in [-1.0, 1.0]:
					esf(peito, Vector3(0.26 * s, 0.02, 0.45), Vector3(0.24, 0.24, 0.3), azul)   # ombreira
					for k in 3:   # pontas nos ombros
						cone(peito, Vector3(0.3 * s, 0.1, 0.36 + 0.09 * k), 0.035, 0.18, ouro, Vector3(0, 0, -0.55 * s))
			var cab := no_osso(sk, "RigHead_021", f)
			if cab != null:   # coroa de ferro de rei bárbaro
				var ferro := mat(Color(0.3, 0.3, 0.32), 0.9, 0.4)
				anel(cab, Vector3(0, 0.2, -0.02), 0.15, 0.08, ferro)
				for k in 7:
					var a := TAU * k / 7.0
					cone(cab, Vector3(cos(a) * 0.15, 0.23, -0.02 + sin(a) * 0.15), 0.035, 0.15, ferro)
				esf(cab, Vector3(0, 0.21, 0.135), Vector3(0.05, 0.05, 0.03), mat(Color(0.7, 0.1, 0.08), 0.3, 0.2, Color(0.5, 0.05, 0.02), 0.6))
		"lobo":
			if sk == null:
				return raiz
			var malha := mat(Color(0.55, 0.57, 0.62), 1.0, 0.45)
			var peito := no_osso(sk, "Brust_029", f)
			if peito != null:   # cota de malha com placa gravada com a lua
				esf(peito, Vector3(0, -0.12, 0.05), Vector3(0.48, 0.5, 0.7), malha)
				esf(peito, Vector3(0, -0.28, 0.33), Vector3(0.3, 0.32, 0.12), azul)
				var lua := mat(Color(0.85, 0.88, 0.95), 1.0, 0.15, Color(0.5, 0.6, 0.9), 0.5)
				esf(peito, Vector3(0.015, -0.27, 0.385), Vector3(0.15, 0.15, 0.03), lua)
				esf(peito, Vector3(0.055, -0.255, 0.395), Vector3(0.13, 0.13, 0.03), azul)   # recorte: vira lua crescente
			var cab := no_osso(sk, "Kopf_03", f)
			if cab != null:   # diadema lunar com pedra azul
				anel(cab, Vector3(0, 0.13, 0.04), 0.13, 0.025, ouro, Vector3(0.3, 0, 0))
				esf(cab, Vector3(0, 0.15, 0.17), Vector3(0.05, 0.05, 0.03), mat(Color(0.2, 0.45, 1.0), 0.2, 0.1, Color(0.2, 0.45, 1.0), 1.4))
		"fenix":
			if sk == null:
				return raiz
			var pena := mat_pena(1.0)
			var dor := no_osso(sk, "B_Spine_02", f)
			if dor != null:   # penas de metal douradas no peito e nas costas (fênix olha para +X)
				for k in 7:
					var t := float(k) / 6.0
					var mi := MeshInstance3D.new()
					mi.mesh = Pet.pena(0.55, 0.16, Color(1.0, 0.85, 0.35), Color(0.75, 0.5, 0.12))
					mi.material_override = pena
					mi.position = Vector3(0.1, 0.12, lerpf(-0.18, 0.18, t))
					mi.rotation = Vector3(PI / 2.0, 0, PI + 0.4)
					dor.add_child(mi)
			var cab := no_osso(sk, "b_Head_06", f)
			if cab != null:   # coroa de chamas com rubi
				anel(cab, Vector3(-0.05, 0.18, 0), 0.11, 0.06, ouro)
				var fogo := FENIX._fogo(false, true)
				fogo.albedo_color = Color(1.0, 0.45, 0.1)
				fogo.disable_fog = true
				for k in 5:
					var a := TAU * k / 5.0
					cone(cab, Vector3(-0.05 + cos(a) * 0.1, 0.2, sin(a) * 0.1), 0.035, 0.14, ouro)
					cone(cab, Vector3(-0.05 + cos(a) * 0.1, 0.27, sin(a) * 0.1), 0.03, 0.12, fogo)
				esf(cab, Vector3(0.06, 0.19, 0), Vector3(0.035, 0.05, 0.05), mat(Color(0.85, 0.05, 0.1), 0.3, 0.1, Color(0.8, 0.0, 0.05), 1.0))
		"cavalo":
			# sem esqueleto: as peças vão pela caixa do modelo (o pet olha para -Z)
			var bb := Fit.bounds(corpo)   # no espaço do corpo (antes de pôr as peças)
			var c := bb.get_center()
			var alt := bb.size.y
			var comp := bb.size.z
			var peito := Vector3(c.x, bb.position.y + alt * 0.52, bb.position.z + comp * 0.2)
			esf(raiz, peito, Vector3(alt * 0.3, alt * 0.32, alt * 0.18), azul)   # placas do peito
			for s: float in [-1.0, 1.0]:   # asas gravadas (douradas) nas placas
				asa(raiz, peito + Vector3(0.0, alt * 0.03, -comp * 0.09), s, 4, alt * 0.16, alt * 0.05, OURO, OURO.lightened(0.3), ouro, -10.0, 40.0)
			var cabeca := Vector3(c.x, bb.end.y - alt * 0.06, bb.position.z + comp * 0.06)
			var louro := mat(OURO, 1.0, 0.3, OURO, 0.2)
			anel(raiz, cabeca, alt * 0.06, alt * 0.02, louro)   # coroa de louros
			for k in 10:
				var a := TAU * k / 10.0
				esf(raiz, cabeca + Vector3(cos(a) * alt * 0.065, alt * 0.01, sin(a) * alt * 0.065), Vector3(alt * 0.012, alt * 0.035, alt * 0.02), louro, Vector3(0, -a, 0.6))
	raiz.set_meta("pecas", pecas.duplicate())
	return raiz

## Tira uma armadura montada por `pet()` (a raiz e as peças presas aos ossos).
static func tirar(raiz: Node) -> void:
	if raiz == null or not is_instance_valid(raiz):
		return
	for n in raiz.get_meta("pecas", []):
		if is_instance_valid(n):
			n.queue_free()
	raiz.queue_free()

const FENIX := preload("res://scripts/fenix.gd")

# ---------- armadura da fusão (herói) ----------
## Cores por classe: [corpo (metal), detalhe, olhos/brilho].
const FUSAO := {
	"lanceiro": [Color(0.86, 0.88, 0.92), Color(0.05, 0.05, 0.06), Color(0.0, 0.0, 0.0)],     # prata brilhante, detalhes pretos
	"arqueiro": [Color(0.05, 0.05, 0.06), Color(0.62, 0.64, 0.68), Color(0.25, 0.2, 0.55)],    # negra, detalhes cinza-claro
	"guerreiro": [Color(0.96, 0.96, 0.98), Color(1.0, 0.78, 0.3), Color(1.0, 0.85, 0.4)],      # branca, detalhes dourados
	"mago": [Color(0.75, 0.16, 0.04), Color(1.0, 0.75, 0.25), Color(1.0, 0.5, 0.1)],           # fogo, penas douradas
}

static func mat_corpo(classe: String) -> StandardMaterial3D:
	var c: Array = FUSAO.get(classe, FUSAO.guerreiro)
	match classe:
		"lanceiro":
			return mat(c[0], 1.0, 0.16)
		"arqueiro":
			return mat(c[0], 0.85, 0.3)
		"mago":
			return mat(c[0], 0.8, 0.3, Color(1.0, 0.3, 0.05), 0.35)
	return mat(c[0], 0.35, 0.25)

## Monta a armadura da fusão no esqueleto do herói. Devolve as asas (para baterem) — pode ser vazio;
## as peças presas aos ossos ficam em `pecas`.
static func heroi(sk: Skeleton3D, classe: String) -> Array:
	var c: Array = FUSAO.get(classe, FUSAO.guerreiro)
	var corpo := mat_corpo(classe)
	var det := mat(c[1], 0.9, 0.3, c[1], 0.12 if classe in ["guerreiro", "mago"] else 0.0)
	var asas: Array = []
	pecas = []
	# ---- tronco, ombros, braços e pernas (comuns) ----
	var p3 := no_osso(sk, "spine_03")
	if p3 != null:
		esf(p3, Vector3(0, 0.05, 0.05), Vector3(0.38, 0.36, 0.28), corpo)                # peitoral
		caixa(p3, Vector3(0, -0.11, 0.06), Vector3(0.34, 0.03, 0.26), det)               # friso de baixo
	var p1 := no_osso(sk, "spine_01")
	if p1 != null:
		anel(p1, Vector3(0, -0.04, 0.0), 0.16, 0.06, det)                                # cinto
		caixa(p1, Vector3(0, -0.04, 0.165), Vector3(0.08, 0.07, 0.02), det)              # fivela
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		var om := no_osso(sk, "upperarm_" + lado)
		if om != null:
			esf(om, Vector3(0.02 * s, 0.05, 0), Vector3(0.21, 0.17, 0.21), corpo)          # ombreira
			anel(om, Vector3(0.02 * s, 0.0, 0), 0.1, 0.03, det)
		var ab := no_osso(sk, "lowerarm_" + lado)
		if ab != null:
			esf(ab, Vector3(0.13 * s, 0, 0), Vector3(0.24, 0.1, 0.1), corpo)               # braçadeira
		var co := no_osso(sk, "thigh_" + lado)
		if co != null:
			esf(co, Vector3(0, -0.18, 0.01), Vector3(0.16, 0.34, 0.17), corpo)             # coxote
		var ca := no_osso(sk, "calf_" + lado)
		if ca != null:
			esf(ca, Vector3(0, -0.2, 0.02), Vector3(0.13, 0.32, 0.14), corpo)              # caneleira
			esf(ca, Vector3(0, 0.0, 0.05), Vector3(0.1, 0.09, 0.06), det)                  # joelheira
	var cab := no_osso(sk, "Head")
	if cab == null:
		cab = no_osso(sk, "head")
	match classe:
		"lanceiro":
			_urso(cab, p3, c)
		"arqueiro":
			_lobo(cab, p3, sk, corpo, det, c)
		"guerreiro":
			asas = _cavalo(cab, p3, corpo, det, c)
		"mago":
			asas = _fenix(cab, p3, sk, corpo, det, c)
	return asas

## Lanceiro + urso: capacete em forma de cabeça de urso cinza, peitoral de prata com duas patas de urso.
static func _urso(cab: Node3D, p3: Node3D, c: Array) -> void:
	var cinza := mat(Color(0.5, 0.5, 0.53), 0.9, 0.3)
	var preto := mat(c[1], 0.6, 0.25)
	if cab != null:
		esf(cab, Vector3(0, 0.11, 0.0), Vector3(0.29, 0.28, 0.3), cinza)                   # crânio do urso
		esf(cab, Vector3(0, 0.08, 0.14), Vector3(0.16, 0.12, 0.15), cinza)                 # focinho
		esf(cab, Vector3(0, 0.1, 0.215), Vector3(0.07, 0.045, 0.04), preto)                # nariz
		caixa(cab, Vector3(0, 0.035, 0.18), Vector3(0.1, 0.012, 0.03), preto)              # boca
		for s: float in [-1.0, 1.0]:
			esf(cab, Vector3(0.11 * s, 0.24, -0.01), Vector3(0.085, 0.085, 0.045), cinza)   # orelha
			esf(cab, Vector3(0.11 * s, 0.24, 0.005), Vector3(0.05, 0.05, 0.02), preto)
			esf(cab, Vector3(0.065 * s, 0.155, 0.135), Vector3(0.035, 0.03, 0.02), preto)  # olho
			caixa(cab, Vector3(0.075 * s, 0.185, 0.13), Vector3(0.06, 0.012, 0.02), preto, Vector3(0, 0, 0.3 * s))   # sobrancelha brava
	if p3 != null:   # duas patas de urso no peito
		for s: float in [-1.0, 1.0]:
			var b := Vector3(0.085 * s, 0.07, 0.19)
			esf(p3, b, Vector3(0.085, 0.075, 0.03), cinza)
			esf(p3, b + Vector3(0, -0.005, 0.012), Vector3(0.05, 0.04, 0.015), preto)
			for k in 4:
				var x := lerpf(-0.03, 0.03, k / 3.0)
				esf(p3, b + Vector3(x, 0.05, 0.005), Vector3(0.022, 0.022, 0.015), preto)
				cone(p3, b + Vector3(x, 0.06, 0.012), 0.007, 0.035, preto, Vector3(0.3, 0, 0))   # garras

## Arqueiro + lobo: armadura negra com detalhes cinza-claro e capacete de lobo de olhos negros brilhando.
static func _lobo(cab: Node3D, p3: Node3D, sk: Skeleton3D, corpo: Material, det: Material, c: Array) -> void:
	var olho := mat(Color(0.02, 0.02, 0.03), 1.0, 0.04, c[2], 2.2)   # negro, com um brilho escuro violeta
	if cab != null:
		esf(cab, Vector3(0, 0.11, -0.005), Vector3(0.28, 0.28, 0.3), corpo)               # crânio do lobo
		esf(cab, Vector3(0, 0.075, 0.15), Vector3(0.12, 0.1, 0.24), corpo, Vector3(0.12, 0, 0))   # focinho comprido
		esf(cab, Vector3(0, 0.08, 0.27), Vector3(0.05, 0.04, 0.04), mat(Color(0.12, 0.12, 0.13), 0.5, 0.2))   # ponta do nariz
		caixa(cab, Vector3(0, 0.2, 0.02), Vector3(0.025, 0.02, 0.26), det, Vector3(-0.15, 0, 0))   # crista cinza
		for s: float in [-1.0, 1.0]:
			cone(cab, Vector3(0.085 * s, 0.2, -0.02), 0.045, 0.16, corpo, Vector3(-0.15, 0, -0.25 * s))   # orelha pontuda
			cone(cab, Vector3(0.085 * s, 0.205, -0.008), 0.022, 0.1, det, Vector3(-0.15, 0, -0.25 * s))
			esf(cab, Vector3(0.06 * s, 0.14, 0.13), Vector3(0.04, 0.026, 0.02), olho, Vector3(0, 0, 0.35 * s))   # olho negro brilhando
			caixa(cab, Vector3(0.065 * s, 0.165, 0.128), Vector3(0.06, 0.008, 0.015), det, Vector3(0, 0, 0.35 * s))
			caixa(cab, Vector3(0.1 * s, 0.05, 0.1), Vector3(0.012, 0.06, 0.08), det, Vector3(0, 0.3 * s, 0))   # bochecheira
			var bri := Vfx.bola_luz(0.07, Color(0.55, 0.5, 0.85))   # brilho em volta do olho
			bri.position = Vector3(0.06 * s, 0.14, 0.145)
			cab.add_child(bri)
	if p3 != null:   # detalhes cinza no peito: um V e a cabeça do lobo pequena
		for s: float in [-1.0, 1.0]:
			caixa(p3, Vector3(0.07 * s, 0.07, 0.185), Vector3(0.018, 0.17, 0.012), det, Vector3(0.25, 0, 0.5 * s))
		cone(p3, Vector3(0, 0.0, 0.19), 0.03, 0.08, det, Vector3(PI, 0, 0))
	for lado: String in ["l", "r"]:   # pontas cinza nas ombreiras
		var s := 1.0 if lado == "l" else -1.0
		var om := no_osso(sk, "upperarm_" + lado)
		if om != null:
			for k in 3:
				cone(om, Vector3(0.0 + 0.05 * k * s, 0.12, -0.04 + 0.04 * k), 0.022, 0.09, det, Vector3(0, 0, -0.3 * s))

## Guerreiro + cavalo alado: capacete de cavalo, peitoral branco com asas douradas, armadura branca com dourado.
static func _cavalo(cab: Node3D, p3: Node3D, corpo: Material, det: Material, c: Array) -> Array:
	var asas: Array = []
	if cab != null:
		esf(cab, Vector3(0, 0.11, -0.01), Vector3(0.27, 0.28, 0.3), corpo)                # crânio
		esf(cab, Vector3(0, 0.06, 0.15), Vector3(0.13, 0.13, 0.28), corpo, Vector3(0.35, 0, 0))   # focinho longo do cavalo
		for s: float in [-1.0, 1.0]:
			esf(cab, Vector3(0.035 * s, 0.0, 0.27), Vector3(0.025, 0.02, 0.02), det)       # narina
			cone(cab, Vector3(0.07 * s, 0.22, -0.02), 0.035, 0.12, corpo, Vector3(-0.2, 0, -0.2 * s))   # orelha
			esf(cab, Vector3(0.07 * s, 0.14, 0.11), Vector3(0.045, 0.025, 0.02), det)      # olho dourado
		for k in 7:   # crina dourada da testa até a nuca
			var t := k / 6.0
			caixa(cab, Vector3(0, lerpf(0.25, 0.1, t * t), lerpf(0.06, -0.19, t)), Vector3(0.02, 0.07, 0.04), det, Vector3(lerpf(-0.3, -1.3, t), 0, 0))
		caixa(cab, Vector3(0, 0.09, 0.2), Vector3(0.012, 0.03, 0.2), det, Vector3(0.35, 0, 0))   # friso do focinho
	if p3 != null:
		var mp := mat_pena(1.0, 0.15)
		for s: float in [-1.0, 1.0]:   # asas douradas no peitoral
			asa(p3, Vector3(0.015 * s, 0.07, 0.19), s, 4, 0.16, 0.05, c[1], c[1].lightened(0.35), mp, -15.0, 45.0)
		esf(p3, Vector3(0, 0.07, 0.195), Vector3(0.045, 0.045, 0.02), det)
		for s: float in [-1.0, 1.0]:   # asas grandes nas costas (batem devagar)
			var a := asa(p3, Vector3(0.06 * s, 0.15, -0.17), s, 8, 1.1, 0.2, Color(1, 1, 1), c[1], mp, 0.0, 75.0)
			a.rotation.y = -0.35 * s
			a.set_meta("lado", s)
			asas.append(a)
	return asas

## Mago + fênix: armadura de fogo, capacete de fênix com bico dourado, asas de fogo com penas douradas e
## penas longas diferentes caindo para trás.
static func _fenix(cab: Node3D, p3: Node3D, sk: Skeleton3D, corpo: Material, det: Material, c: Array) -> Array:
	var asas: Array = []
	if cab != null:
		esf(cab, Vector3(0, 0.11, -0.005), Vector3(0.27, 0.27, 0.29), corpo)              # crânio
		cone(cab, Vector3(0, 0.12, 0.13), 0.05, 0.12, det, Vector3(PI / 2.0 + 0.35, 0, 0))   # bico dourado
		for s: float in [-1.0, 1.0]:
			esf(cab, Vector3(0.06 * s, 0.14, 0.12), Vector3(0.04, 0.025, 0.02), mat(Color(1.0, 0.85, 0.3), 0.2, 0.1, c[2], 2.0))
		var mp := mat_pena(0.9, 0.6)
		for k in 5:   # crista de penas douradas e de fogo para trás
			var mi := MeshInstance3D.new()
			mi.mesh = Pet.pena(0.24 - 0.02 * absf(k - 2.0), 0.06, c[1], Color(1.0, 0.3, 0.05))
			mi.material_override = mp
			mi.position = Vector3(lerpf(-0.06, 0.06, k / 4.0), 0.22, 0.02)
			mi.rotation = Vector3(0, PI / 2.0 + lerpf(-0.3, 0.3, k / 4.0), deg_to_rad(40.0))
			cab.add_child(mi)
		var ch := Vfx.chamas(Vector3(0.06, 0.02, 0.08), 0.12, 18)
		ch.position = Vector3(0, 0.26, -0.04)
		cab.add_child(ch)
	if p3 != null:
		esf(p3, Vector3(0, 0.07, 0.19), Vector3(0.07, 0.08, 0.025), mat(Color(1.0, 0.6, 0.1), 0.3, 0.1, Color(1.0, 0.45, 0.05), 2.5))   # brasa no peito
		var mpf := mat_pena(0.5, 0.9)
		for s: float in [-1.0, 1.0]:   # asas de fogo com penas douradas
			var a := asa(p3, Vector3(0.06 * s, 0.15, -0.17), s, 9, 1.15, 0.2, c[1], Color(1.0, 0.25, 0.02), mpf, 0.0, 80.0)
			a.rotation.y = -0.35 * s
			a.set_meta("lado", s)
			asas.append(a)
			var ch2 := Vfx.chamas(Vector3(0.25, 0.04, 0.04), 0.14, 20)
			ch2.position = Vector3(0.5 * s, 0.35, 0)
			a.add_child(ch2)
	var p1 := no_osso(sk, "spine_01")
	if p1 != null:   # penas longas e diferentes caindo para trás (cauda da fênix)
		var mpc := mat_pena(0.6, 0.7)
		for k in 5:
			var mi := MeshInstance3D.new()
			mi.mesh = Pet.pena(0.7 + 0.1 * (2 - absf(k - 2.0)), 0.07, Color(1.0, 0.55, 0.1), Color(0.6, 0.05, 0.15))
			mi.material_override = mpc
			mi.position = Vector3(lerpf(-0.08, 0.08, k / 4.0), -0.05, -0.14)
			mi.rotation = Vector3(0, PI / 2.0 + lerpf(-0.35, 0.35, k / 4.0), deg_to_rad(-70.0))
			p1.add_child(mi)
	return asas
