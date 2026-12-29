class_name ItemProjectile
extends ItemBase
## Itens que saem andando pela pista: o filhote do Ovo de Dino persegue o rival da frente, a Bola de Neve
## rola na faixa de quem jogou e cresce, e o Disco Solar vai, volta e pode acertar duas vezes.
## Todos acompanham as curvas da pista; ao bater na parede, estouram.

const DISCO_OUT: float = 1.5 # segundos indo antes de voltar

var direction: Vector3 = Vector3.FORWARD
var target: KartController
var speed: float = 46.0
var _turn: float = 3.4
var _lane: float = 0.0
var _path: TrackPath
var _path_idx: int = -1
var _legs: Array[Node3D] = []


func _ready() -> void:
	lifetime = 6.0
	arm_time = 0.6
	match type:
		ItemDefs.Type.NEVE:
			speed = 42.0
			radius = 0.8
			lifetime = 5.0
		ItemDefs.Type.DISCO:
			speed = 56.0
			radius = 1.1
			hits_left = 2
	super._ready()


func _build_visual() -> void:
	match type:
		ItemDefs.Type.OVO:
			_look = _model("filhote", 0.95)
			for i in 2:
				var leg: Node3D = SecretLib.part(_look, "perna%d" % i)
				if leg != null:
					_legs.append(leg)
		ItemDefs.Type.NEVE:
			_look = _model("neve", 0.8)
		_:
			_look = _model("disco", 0.85)


func activate(kart: KartController) -> void:
	super.activate(kart)
	var fwd: Vector3 = -kart.global_transform.basis.z
	fwd.y = 0.0
	direction = fwd.normalized()
	global_position = kart.global_position + direction * 3.0 + Vector3(0, _lift(), 0)
	_path = kart.path
	_lane = kart.lateral
	if type != ItemDefs.Type.NEVE:
		target = _find_target(kart)
	AudioManager.play_near("dino" if type == ItemDefs.Type.OVO else "throw", kart)


func _lift() -> float:
	match type:
		ItemDefs.Type.OVO:
			return 0.05
		ItemDefs.Type.NEVE:
			return _size()
	return 0.9


## Raio da bola de neve: cresce enquanto rola.
func _size() -> float:
	return 0.8 + minf(_age, 2.5) * 0.36


func _find_target(kart: KartController) -> KartController:
	var best: KartController = null
	var best_d: float = 90.0
	var fwd: Vector3 = -kart.global_transform.basis.z
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == kart or other.finished or other.eliminated:
			continue
		var ahead: float
		if kart.path == null: # arena: alvo mais próximo dentro do cone frontal
			var to: Vector3 = other.global_position - kart.global_position
			to.y = 0.0
			ahead = to.length() if to.normalized().dot(fwd) > 0.3 else -1.0
		else:
			ahead = kart.path.signed_delta(kart.path_dist, other.path_dist)
		if ahead > 0.0 and ahead < best_d:
			best_d = ahead
			best = other
	return best


func _coming_back() -> bool:
	return type == ItemDefs.Type.DISCO and _age > DISCO_OUT


## Para onde ir agora.
func _goal() -> Vector3:
	if _coming_back() and is_instance_valid(owner_kart):
		return owner_kart.global_position
	var chasing: bool = is_instance_valid(target) and not target.finished and not target.eliminated
	if chasing and (_path == null or global_position.distance_to(target.global_position) < 17.0):
		return target.global_position
	if _path == null:
		return global_position + direction * 10.0
	var at: Dictionary = _path.locate(global_position, _path_idx)
	var d: float = float(at["dist"])
	var lane: float = clampf(target.lateral if chasing else _lane, -_path.half_width + 1.6, _path.half_width - 1.6)
	for o in _path.obstacles: # passa ao lado de pedras e toras
		var gap: float = _path.signed_delta(d, float(o["d"]))
		var need: float = float(o["r"]) + 2.0
		if gap > -1.0 and gap < 24.0 and absf(lane - float(o["lat"])) < need:
			lane = float(o["lat"]) + need * (1.0 if float(o["lat"]) <= 0.0 else -1.0)
	return _path.point_at(d + 13.0) + _path.right_at(d + 13.0) * lane


func _tick(delta: float) -> void:
	var to: Vector3 = _goal() - global_position
	to.y = 0.0
	var back: bool = _coming_back()
	if back and to.length() < 3.0:
		queue_free() # voltou para a mão
		return
	if to.length() > 0.5:
		var limit: float = (9.0 if back else _turn) * delta
		direction = direction.rotated(Vector3.UP, clampf(direction.signed_angle_to(to.normalized(), Vector3.UP), -limit, limit))
	var motion: Vector3 = direction * speed * delta
	if not back:
		var from: Vector3 = global_position + Vector3.UP * maxf(0.7 - _lift(), 0.0)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + motion + direction * 0.8, 2 + KartController.OBSTACLE_LAYER)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			if type == ItemDefs.Type.DISCO:
				_age = DISCO_OUT + 0.01 # bateu na parede: já volta
			else:
				hits_left = 1
				spend_hit()
			return
	global_position += motion
	var ground: float = _lift()
	if _path != null: # sobe e desce rampas e o tobogã junto com o piso
		var at: Dictionary = _path.locate(global_position, _path_idx)
		_path_idx = int(at["idx"])
		ground += _path.floor_y(float(at["dist"]), float(at["lateral"]))
	global_position.y = maxf(ground, move_toward(global_position.y, ground, 14.0 * delta))
	if type == ItemDefs.Type.NEVE:
		_shape.radius = _size()
	_animate(delta)


func _animate(delta: float) -> void:
	if _look == null:
		return
	_look.rotation.y = atan2(-direction.x, -direction.z)
	match type:
		ItemDefs.Type.OVO:
			var step: float = sin(_age * 26.0)
			for i in _legs.size():
				_legs[i].rotation.x = step * (0.9 if i == 0 else -0.9)
			_look.position.y = absf(step) * 0.16
			_look.rotation.z = step * 0.07
		ItemDefs.Type.NEVE:
			_look.scale = Vector3.ONE * _size()
			(_look.get_child(0) as Node3D).rotate_x(-speed * delta / _size())
		_:
			_look.rotation.x = -1.25
			(_look.get_child(0) as Node3D).rotate_z(delta * 18.0)


func _hit_kart(k: KartController) -> bool:
	var ok: bool = k.spin_out(1.5 if type == ItemDefs.Type.NEVE else 1.2, type == ItemDefs.Type.NEVE)
	AudioManager.play_near("gelo" if type == ItemDefs.Type.NEVE and ok else "hit", k)
	return ok
