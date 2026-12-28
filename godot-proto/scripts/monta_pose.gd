extends SkeletonModifier3D
## Cavaleiro montado: prende o quadril no lugar da sela e abre as pernas em volta do pet, por cima da
## animação. O tronco e os braços continuam os da animação (parado, golpe, defesa, magia).

var abre := 0.55      # quanto o joelho vai para o lado
var frente := 0.75    # quanto o joelho vai para a frente
var desce := 0.55     # quanto o joelho desce
var tras := 0.25      # quanto a canela volta para trás
var fecha := 0.12     # quanto a canela volta para junto do pet
var _i := {}
var _esq := Vector3.RIGHT
var _cima := Vector3.UP
var _frente := Vector3.BACK

func preparar(sk: Skeleton3D) -> bool:
	for n: String in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]:
		_i[n] = sk.find_bone(n)
		if _i[n] < 0 and not n.begins_with("ball"):
			return false
	var cab := sk.find_bone("Head")
	if cab < 0:
		cab = sk.find_bone("head")
	if cab < 0:
		return false
	var o := func(b: int) -> Vector3: return sk.get_bone_global_rest(b).origin
	_esq = (o.call(_i.thigh_l) - o.call(_i.thigh_r)).normalized()
	_cima = (o.call(cab) - o.call(_i.pelvis)).normalized()
	_frente = _esq.cross(_cima).normalized()
	_esq = _cima.cross(_frente).normalized()
	return true

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _i.is_empty():
		return
	var p := sk.get_bone_global_pose(_i.pelvis)   # a corrida e os golpes mexem o quadril: na sela ele fica parado
	p.origin = sk.get_bone_global_rest(_i.pelvis).origin
	sk.set_bone_global_pose(_i.pelvis, p)
	for l: String in ["l", "r"]:
		var lado := _esq if l == "l" else -_esq
		_apontar(sk, _i["thigh_" + l], _i["calf_" + l], lado * abre + _frente * frente - _cima * desce)
		_apontar(sk, _i["calf_" + l], _i["foot_" + l], -_cima - _frente * tras - lado * fecha)
		if _i["ball_" + l] >= 0:
			_apontar(sk, _i["foot_" + l], _i["ball_" + l], _frente - _cima * 0.25 + lado * 0.25)

## Gira o osso (a partir da pose de descanso) para o osso filho ficar na direção pedida.
func _apontar(sk: Skeleton3D, osso: int, filho: int, dir: Vector3) -> void:
	var r := sk.get_bone_global_rest(osso)
	var d0 := (sk.get_bone_global_rest(filho).origin - r.origin).normalized()
	var g := sk.get_bone_global_pose(osso)
	g.basis = Basis(Quaternion(d0, dir.normalized())) * r.basis
	sk.set_bone_global_pose(osso, g)
