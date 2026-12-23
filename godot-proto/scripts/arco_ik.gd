extends SkeletonModifier3D
## Arqueiro: o arco fica na MÃO ESQUERDA. Ao atirar (`disparar()`), o tronco vira de lado, o braço
## esquerdo levanta o arco apontando para a frente e a mão direita puxa a corda até o queixo e solta.
## Tudo por IK de dois ossos, depois da animação (o corpo continua com a animação de idle/corrida).

const SOLTA := 0.4        # s até soltar a flecha (main.gd espera o mesmo tempo para lançar a flecha)
const FIM := 0.8          # s até baixar o arco de novo
const GIRO_TRONCO := 55.0 # graus que o tronco vira para a direita (ombro esquerdo para o alvo)
const COMPRIMENTO := 1.15 # tamanho do arco em metros (escala do herói)
const DESCANSO := Vector3(0.12, 0.66, 0.4)   # mão esquerda parada: lado, abaixo do ombro, à frente (x braço)
const INCLINA_DESCANSO := 0.22               # arco parado: quase em pé, ponta de cima um pouco para a frente
const DEFESA_FRENTE := 0.92                  # defesa: mãos à frente do peito (x braço)
const DEFESA_ABRE := 0.24                    # defesa: meia distância entre as mãos (x braço)
const DEFESA_VEL := 7.0                      # rapidez para entrar/sair da pose de defesa

var arco: Node3D          # modelo do arco (top_level, posicionado aqui a cada quadro)
var mira_cima := 0.0      # rad: quanto a mira sobe (flecha para o céu)
var defesa := false       # botão DEFESA: segura o arco deitado com as duas mãos à frente do peito
var _d := 0.0             # quanto está na pose de defesa (0..1)
var flecha: Node3D        # flecha encaixada na corda durante a puxada
var corda: MeshInstance3D # arco com corda que estica (blend shape 0 "puxar"; modelo do Blender na fusão)
var punhos := false       # fecha os dedos em volta do arco e da corda (modelo da fusão)
const CORDA_X := 0.113    # corda parada: distância até o punho (tamanho do arco = 1)
const CORDA_CURSO := 0.52 # quanto a corda anda com o blend shape em 1
const DEDOS_ARCO := 58.0  # graus de cada junta dos dedos fechados
var _t := FIM             # tempo desde o último disparo
var _ok := false
var _i := {}              # índices dos ossos
var _esq := Vector3.RIGHT # eixos do esqueleto (pose de descanso): esquerda, cima, frente
var _cima := Vector3.UP
var _frente := Vector3.BACK

## inclina_graus: mira para cima (0 = reto para a frente; Chuva de Flechas: MIRA_CHUVA do combat_controller).
func disparar(inclina_graus := 0.0) -> void:
	_t = 0.1 if (_t > 0.1 and _t < FIM) else 0.0   # já mirando: só puxa de novo
	mira_cima = deg_to_rad(inclina_graus)

func _process(delta: float) -> void:
	_t = minf(_t + delta, FIM)
	_d = move_toward(_d, 1.0 if defesa else 0.0, DEFESA_VEL * delta)

func _preparar(sk: Skeleton3D) -> bool:
	for n in ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "spine_01", "spine_03", "head", "thigh_l", "thigh_r", "pelvis"]:
		var k := sk.find_bone(n)
		if k < 0:
			k = sk.find_bone(n.capitalize())   # nos heróis a cabeça é "Head"
		if k < 0:
			push_warning("arco_ik: osso não achado: " + n)
			return false
		_i[n] = k
	var rest := func(n: String) -> Vector3: return sk.get_bone_global_rest(_i[n]).origin
	_esq = (rest.call("thigh_l") - rest.call("thigh_r")).normalized()
	_cima = (rest.call("head") - rest.call("pelvis")).normalized()
	_frente = _esq.cross(_cima).normalized()
	_esq = _cima.cross(_frente).normalized()
	_ok = true
	return true

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or (not _ok and not _preparar(sk)):
		return
	var w := smoothstep(0.0, 0.12, _t) * (1.0 - smoothstep(0.55, FIM, _t))   # quanto está mirando
	var puxa := smoothstep(0.1, SOLTA - 0.02, _t)
	var inc := mira_cima * w
	var fm := (_frente * cos(inc) + _cima * sin(inc)).normalized()   # direção da mira (sobe com mira_cima)
	if w > 0.001:
		_girar(sk, _i.spine_01, -GIRO_TRONCO * 0.5 * w)
		_girar(sk, _i.spine_03, -GIRO_TRONCO * 0.5 * w)
		_girar(sk, _i.head, GIRO_TRONCO * 0.8 * w)   # a cabeça continua olhando o alvo
		if inc > 0.01:   # mirando para o céu: tronco inclina para trás e a cabeça olha para cima
			_inclinar(sk, _i.spine_03, -inc * 0.25)
			_inclinar(sk, _i.head, -inc * 0.45)
	# braço esquerdo sempre guiado: descansando, cotovelo dobrado e arco em pé ao lado do corpo; mirando, braço esticado
	var o_e := sk.get_bone_global_pose(_i.upperarm_l).origin
	var l_e := _comp(sk, "upperarm_l", "lowerarm_l") + _comp(sk, "lowerarm_l", "hand_l")
	var alvo_e := o_e + fm * l_e * 0.97 + _cima * l_e * 0.04
	var descanso := o_e - _cima * l_e * DESCANSO.y + _frente * l_e * DESCANSO.z + _esq * l_e * DESCANSO.x
	var alvo_mao_e := descanso.lerp(alvo_e, w)
	var polo_e := (-_cima - _frente * 0.7 + _esq * 0.25).lerp(-_cima + _esq * 0.3, w)
	var d := smoothstep(0.0, 1.0, _d) * (1.0 - w)
	var centro := Vector3.ZERO
	if d > 0.001:   # defesa: as duas mãos à frente do peito, arco deitado entre elas
		var meio := (o_e + sk.get_bone_global_pose(_i.upperarm_r).origin) * 0.5
		centro = meio + _frente * l_e * DEFESA_FRENTE - _cima * l_e * 0.04
		alvo_mao_e = alvo_mao_e.lerp(centro + _esq * l_e * DEFESA_ABRE, d)
		polo_e = polo_e.lerp(-_cima + _esq * 0.7, d)
	_ik(sk, "upperarm_l", "lowerarm_l", "hand_l", alvo_mao_e, polo_e)
	if d > 0.001 and w <= 0.001:
		var mao := sk.get_bone_global_pose(_i.hand_r).origin
		_ik(sk, "upperarm_r", "lowerarm_r", "hand_r", mao.lerp(centro - _esq * l_e * DEFESA_ABRE, d), -_cima - _esq * 0.7)
	if w > 0.001:
		var cabeca := sk.get_bone_global_pose(_i.head).origin
		var corda := alvo_e - fm * l_e * 0.2
		var queixo := cabeca + _frente * l_e * 0.12 - _esq * l_e * 0.08 - _cima * l_e * 0.02
		var mao_d := sk.get_bone_global_pose(_i.hand_r).origin
		var alvo_d := corda.lerp(queixo, puxa)
		_ik(sk, "upperarm_r", "lowerarm_r", "hand_r", mao_d.lerp(alvo_d, w), -_esq - _frente * 0.4 + _cima * 0.3)
	if punhos:
		_fechar(sk, "l", 1.0)
		_fechar(sk, "r", maxf(w * (1.0 - smoothstep(SOLTA, SOLTA + 0.05, _t) * 0.7), 0.5))
	_posicionar(sk, w, puxa)

## Dobra os dedos da mão `l`/`r` para dentro da palma.
func _fechar(sk: Skeleton3D, lado: String, quanto: float) -> void:
	var o := func(n: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(n + "_" + lado)).origin
	if sk.find_bone("middle_01_" + lado) < 0 or sk.find_bone("pinky_01_" + lado) < 0:
		return
	var dedo: Vector3 = (o.call("middle_01") - o.call("hand")).normalized()
	var largura: Vector3 = (o.call("index_01") - o.call("pinky_01")).normalized()
	var palma := dedo.cross(largura) * (1.0 if lado == "l" else -1.0)
	var eixo := dedo.cross(palma).normalized()
	for d: String in ["index", "middle", "ring", "pinky"]:
		for k: Array in [["_01_", 1.0], ["_02_", 1.15], ["_03_", 0.7]]:
			var i := sk.find_bone(d + String(k[0]) + lado)
			if i < 0:
				continue
			var g := sk.get_bone_global_pose(i)
			g.basis = Basis(eixo, deg_to_rad(DEDOS_ARCO * float(k[1]) * quanto)) * g.basis
			sk.set_bone_global_pose(i, g)
			sk.force_update_bone_child_transform(i)

## Inclina o osso para trás/para a frente (gira em volta do eixo esquerda-direita).
func _inclinar(sk: Skeleton3D, osso: int, ang: float) -> void:
	var g := sk.get_bone_global_pose(osso)
	g.basis = Basis(_esq, ang) * g.basis
	sk.set_bone_global_pose(osso, g)
	sk.force_update_bone_child_transform(osso)

func _comp(sk: Skeleton3D, a: String, b: String) -> float:
	return sk.get_bone_global_pose(_i[a]).origin.distance_to(sk.get_bone_global_pose(_i[b]).origin)

func _girar(sk: Skeleton3D, osso: int, graus: float) -> void:
	var g := sk.get_bone_global_pose(osso)
	g.basis = Basis(_cima, deg_to_rad(graus)) * g.basis
	sk.set_bone_global_pose(osso, g)
	sk.force_update_bone_child_transform(osso)

## IK de dois ossos com o cotovelo puxado para o lado `polo`.
func _ik(sk: Skeleton3D, a: String, b: String, c: String, alvo: Vector3, polo: Vector3) -> void:
	var i1: int = _i[a]
	var i2: int = _i[b]
	var i3: int = _i[c]
	var p1 := sk.get_bone_global_pose(i1).origin
	var p2 := sk.get_bone_global_pose(i2).origin
	var p3 := sk.get_bone_global_pose(i3).origin
	var l1 := p1.distance_to(p2)
	var l2 := p2.distance_to(p3)
	var v := alvo - p1
	var d := clampf(v.length(), 0.05 * (l1 + l2), (l1 + l2) * 0.995)
	var dir := v.normalized()
	var a1 := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a1 * a1))
	var pl := polo - dir * polo.dot(dir)
	if pl.length() < 0.001:
		pl = -_cima
	var cotovelo := p1 + dir * a1 + pl.normalized() * h
	_apontar(sk, i1, i2, cotovelo)
	_apontar(sk, i2, i3, p1 + dir * d)

func _apontar(sk: Skeleton3D, osso: int, filho: int, destino: Vector3) -> void:
	var g := sk.get_bone_global_pose(osso)
	var atual := sk.get_bone_global_pose(filho).origin - g.origin
	var novo := destino - g.origin
	if atual.length() < 0.0001 or novo.length() < 0.0001:
		return
	g.basis = Basis(Quaternion(atual.normalized(), novo.normalized())) * g.basis
	sk.set_bone_global_pose(osso, g)
	sk.force_update_bone_child_transform(osso)

## Arco no punho esquerdo: limbos em pé quando mira, apontando para a frente quando o braço está baixo.
func _posicionar(sk: Skeleton3D, w: float, puxa: float) -> void:
	if arco == null:
		return
	var gt := sk.global_transform
	var cot := gt * sk.get_bone_global_pose(_i.lowerarm_l).origin
	var pulso := gt * sk.get_bone_global_pose(_i.hand_l).origin
	var ante := (pulso - cot).normalized()               # direção do antebraço (mundo)
	var esc := gt.basis.get_scale().x
	var frente := (gt.basis * _frente).normalized()
	var cima := (gt.basis * _cima).normalized()
	var punho := pulso + ante * 0.08 * esc
	var y_parado := (cima + frente * INCLINA_DESCANSO).normalized()   # parado: em pé, ponta de cima um pouco à frente
	var y_mira := cima - ante * cima.dot(ante)                          # mirando: em pé, perpendicular ao antebraço
	if y_mira.length() < 0.01:
		y_mira = cima
	var y := y_parado.slerp(y_mira.normalized(), w).normalized()
	var x := ante - y * ante.dot(y)                       # -X do modelo é o lado da corda (para o arqueiro)
	if x.length() < 0.01:
		x = -frente
	x = x.normalized()
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	var s := COMPRIMENTO * esc
	var b := Basis(x, y, z)
	var d := smoothstep(0.0, 1.0, _d) * (1.0 - w)
	if d > 0.001:   # defesa: limbos na horizontal (para o lado), corda virada para o peito, entre as duas mãos
		var esq := (gt.basis * _esq).normalized()
		var mao_d := gt * sk.get_bone_global_pose(_i.hand_r).origin
		var bd := Basis(frente, esq, frente.cross(esq).normalized())
		b = Basis(b.get_rotation_quaternion().slerp(bd.get_rotation_quaternion(), d))
		punho = punho.lerp((pulso + mao_d) * 0.5, d)
	arco.global_transform = Transform3D(Basis(b.x * s, b.y * s, b.z * s), punho)
	if corda != null and is_instance_valid(corda) and corda.get_blend_shape_count() > 0:   # a corda acompanha a mão até soltar
		var estica := 0.0
		if w > 0.6 and _t < SOLTA:
			var md := gt * sk.get_bone_global_pose(_i.hand_r).origin
			estica = clampf(((punho - md).length() / s - CORDA_X) / CORDA_CURSO, 0.0, 1.2) * smoothstep(0.6, 1.0, w)
		corda.set_blend_shape_value(0, estica)
	if flecha == null:
		return
	var nocada := w > 0.6 and _t < SOLTA
	flecha.visible = nocada
	if nocada:
		var mao_d := gt * sk.get_bone_global_pose(_i.hand_r).origin
		var corda := mao_d + (mao_d - gt * sk.get_bone_global_pose(_i.lowerarm_r).origin).normalized() * 0.06 * esc
		var ponta := punho + (punho - corda).normalized() * 0.12 * esc
		if corda.distance_to(ponta) > 0.05 * esc:
			flecha.global_position = corda
			flecha.look_at(ponta, cima)
			flecha.scale = Vector3.ONE * esc
