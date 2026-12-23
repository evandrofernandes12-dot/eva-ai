extends SkeletonModifier3D
## Mago fundido com a fênix (fusao.gd): segura o cajado em pé com a mão direita fechada, à frente do corpo.
## Quando a animação de golpe toca, levanta o cajado e joga a magia para a frente; na defesa, cruza o cajado no peito.
## IK de dois ossos depois da animação, como o arco_ik.gd.

const DEDOS := 62.0                          # graus de cada junta dos dedos fechados
const PEGA := Vector2(0.085, 0.022)          # punho: distância do osso da mão, ao longo dos dedos e para a palma (m)
const DESCANSO := Vector3(-0.17, -0.33, 0.27)   # mão parada em relação ao ombro: esquerda, cima, frente (m)
const ERGUE := Vector3(-0.16, 0.30, 0.24)       # antes do golpe
const JOGA := Vector3(0.05, 0.02, 0.52)         # soltando a magia
const DEFESA := Vector3(0.12, -0.10, 0.42)      # cajado cruzado na frente do peito
const UP_DESCANSO := Vector3(-0.06, 1.0, 0.10)  # para onde aponta a fênix do cajado
const UP_ERGUE := Vector3(-0.10, 1.0, -0.16)
const UP_JOGA := Vector3(0.02, 0.42, 0.95)
const UP_DEFESA := Vector3(0.75, 0.75, 0.12)

var cajado: Node3D             # top_level, posto na mão a cada quadro
var topo: Marker3D             # fogo do cajado: de onde sai a magia
var segue: Array = []          # marcadores do cajado da classe, levados para o fogo do novo
var ap: AnimationPlayer
var anim_golpe := ""
var anim_defesa := ""
var golpe := 0.0               # 0..1 no gesto de jogar a magia (as asas usam)
var ergue := 0.0
var _d := 0.0
var _ok := false
var _i := {}
var _esq := Vector3.RIGHT
var _cima := Vector3.UP
var _frente := Vector3.BACK

func _process(delta: float) -> void:
	var p := -1.0   # posição na animação de golpe (0..1)
	var def := false
	if ap != null and is_instance_valid(ap) and ap.is_playing():
		var n := String(ap.current_animation)
		if n == anim_golpe and n != "":
			p = ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
		def = n == anim_defesa and n != ""
	var e := 0.0
	var g := 0.0
	if p >= 0.0:
		e = smoothstep(0.0, 0.10, p) * (1.0 - smoothstep(0.14, 0.26, p))
		g = smoothstep(0.14, 0.26, p) * (1.0 - smoothstep(0.75, 1.0, p))   # a magia sai em ~0.29 (main._atirar)
	ergue = move_toward(ergue, e, 12.0 * delta)
	golpe = move_toward(golpe, g, (12.0 if g > golpe else 3.5) * delta)   # o jogo corta a animação no meio: a volta é suave
	_d = move_toward(_d, 1.0 if def else 0.0, 6.0 * delta)

func _preparar(sk: Skeleton3D) -> bool:
	for n: String in ["upperarm_r", "lowerarm_r", "hand_r", "middle_01_r", "index_01_r", "pinky_01_r", "thigh_l", "thigh_r", "pelvis", "Head", "spine_03"]:
		var k := sk.find_bone(n)
		if k < 0:
			push_warning("cajado_ik: osso não achado: " + n)
			return false
		_i[n] = k
	var r := func(n: String) -> Vector3: return sk.get_bone_global_rest(_i[n]).origin
	_esq = (r.call("thigh_l") - r.call("thigh_r")).normalized()
	_cima = (r.call("Head") - r.call("pelvis")).normalized()
	_frente = _esq.cross(_cima).normalized()
	_esq = _cima.cross(_frente).normalized()
	_ok = true
	return true

func _eixos(v: Vector3) -> Vector3:   # (esquerda, cima, frente) -> espaço do esqueleto
	return _esq * v.x + _cima * v.y + _frente * v.z

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or (not _ok and not _preparar(sk)):
		return
	var g := golpe
	var e := ergue
	var d := _d * (1.0 - maxf(g, e))
	var o := func(n: String) -> Vector3: return sk.get_bone_global_pose(_i[n]).origin
	var alvo := DESCANSO.lerp(ERGUE, e).lerp(JOGA, g).lerp(DEFESA, d)
	var up := UP_DESCANSO.lerp(UP_ERGUE, e).lerp(UP_JOGA, g).lerp(UP_DEFESA, d)
	_ik(sk, _i["upperarm_r"], _i["lowerarm_r"], _i["hand_r"], (o.call("upperarm_r") as Vector3) + _eixos(alvo), _eixos(Vector3(-0.7, -0.3, -0.7)))
	# mão: dedos para a frente, palma para dentro
	var dedo: Vector3 = ((o.call("middle_01_r") as Vector3) - o.call("hand_r")).normalized()
	var larg: Vector3 = ((o.call("index_01_r") as Vector3) - o.call("pinky_01_r")).normalized()
	var palma := -dedo.cross(larg).normalized()
	var de := Basis(dedo, palma, dedo.cross(palma)).orthonormalized()
	var vd := _eixos(Vector3(0.1, -0.05, 1.0)).normalized()
	var u := _eixos(up).normalized()
	vd = (vd - u * vd.dot(u) * 0.6).normalized()   # o punho acompanha a inclinação do cajado
	var vp := _esq - vd * _esq.dot(vd)
	var para := Basis(vd, vp.normalized(), vd.cross(vp.normalized()))
	var m := sk.get_bone_global_pose(_i["hand_r"])
	m.basis = (para * de.transposed()) * m.basis
	sk.set_bone_global_pose(_i["hand_r"], m)
	sk.force_update_bone_child_transform(_i["hand_r"])
	var eixo := vd.cross(vp).normalized()
	for f: String in ["index", "middle", "ring", "pinky"]:
		for k: Array in [["_01_r", 1.0], ["_02_r", 1.15], ["_03_r", 0.7]]:
			var i := sk.find_bone(f + String(k[0]))
			if i < 0:
				continue
			var q := sk.get_bone_global_pose(i)
			q.basis = Basis(eixo, deg_to_rad(DEDOS * float(k[1]))) * q.basis
			sk.set_bone_global_pose(i, q)
			sk.force_update_bone_child_transform(i)
	if cajado == null or not is_instance_valid(cajado):
		return
	var z := (_frente - u * _frente.dot(u)).normalized()
	var t := Transform3D(Basis(u.cross(z), u, z), m.origin + vd * PEGA.x + vp.normalized() * PEGA.y)
	cajado.global_transform = sk.global_transform * t
	for n in segue:
		if is_instance_valid(n) and (n as Node3D).is_inside_tree():
			(n as Node3D).global_position = topo.global_position

func _ik(sk: Skeleton3D, i1: int, i2: int, i3: int, alvo: Vector3, polo: Vector3) -> void:
	var p1 := sk.get_bone_global_pose(i1).origin
	var l1 := p1.distance_to(sk.get_bone_global_pose(i2).origin)
	var l2 := sk.get_bone_global_pose(i2).origin.distance_to(sk.get_bone_global_pose(i3).origin)
	var v := alvo - p1
	var d := clampf(v.length(), 0.05 * (l1 + l2), (l1 + l2) * 0.995)
	var dir := v.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var pl := polo - dir * polo.dot(dir)
	_apontar(sk, i1, i2, p1 + dir * a + pl.normalized() * sqrt(maxf(0.0, l1 * l1 - a * a)))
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
