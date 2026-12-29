class_name FollowCamera
extends Camera3D
## Câmera de perseguição suave: fica atrás do kart, atrasa um pouco nas curvas/drift,
## abre o FOV com a velocidade e treme levemente em batidas. Na largada fica mais alta, não
## atravessa paredes e esconde os karts que tapam a visão.

@export var distance: float = 7.5
@export var height: float = 3.5
@export var look_height: float = 1.2

var target: KartController
var _heading: Vector3 = Vector3.FORWARD
var _shake: float = 0.0
var _start_lift: float = 1.0 # 1 = parado no grid, 0 = correndo


func _ready() -> void:
	target = get_parent() as KartController
	if target == null:
		return
	_heading = -target.global_transform.basis.z
	_heading.y = 0.0
	_heading = _heading.normalized()
	global_position = target.global_position - _heading * distance + Vector3.UP * (height + 2.2)
	target.hit_wall.connect(func(impact: float) -> void: _shake = clampf(impact * 0.02, 0.0, 0.5))
	target.bumped.connect(func() -> void: _shake = 0.15)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var fwd: Vector3 = -target.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() > 0.01:
		var rate: float = 3.2 if target.drifting else 6.5
		_heading = _heading.slerp(fwd.normalized(), clampf(delta * rate, 0.0, 1.0)).normalized()
	_start_lift = move_toward(_start_lift, 1.0 if target.controls_locked else 0.0, delta * 0.6)
	var dist: float = distance + (0.8 if target.boost_timer > 0.0 else 0.0)
	var desired: Vector3 = target.global_position - _heading * dist + Vector3.UP * (height + 2.2 * _start_lift)
	desired = _keep_inside(desired)
	if global_position.distance_to(desired) > 30.0: # Mini-Portal ou volta à pista: a câmera vai junto
		global_position = desired
		_heading = fwd.normalized()
	global_position = global_position.lerp(desired, clampf(delta * 9.0, 0.0, 1.0))
	var look_at_pos: Vector3 = target.global_position + Vector3.UP * look_height + _heading * 3.0
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		look_at_pos += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake
	look_at(look_at_pos, Vector3.UP)
	if current: # na apresentação a câmera é outra
		_hide_blockers()
	var ratio: float = clampf(absf(target.speed) / maxf(target.stats.max_speed, 1.0), 0.0, 1.3)
	var fov_target: float = 68.0 + ratio * 8.0 + (10.0 if target.boost_timer > 0.0 else 0.0)
	fov = lerpf(fov, fov_target, clampf(delta * 4.0, 0.0, 1.0))


## Se houver parede entre o kart e a câmera, a câmera fica do lado de dentro.
func _keep_inside(desired: Vector3) -> Vector3:
	var from: Vector3 = target.global_position + Vector3.UP * look_height
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, desired, 2 + KartController.OBSTACLE_LAYER)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return desired
	return (hit["position"] as Vector3) + (from - desired).normalized() * 0.5


## Kart colado na câmera, ou entre ela e o jogador, fica invisível por um instante.
func _hide_blockers() -> void:
	var goal: Vector3 = target.global_position + Vector3.UP * 0.8
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == target or other.eliminated:
			continue
		var p: Vector3 = other.global_position + Vector3.UP * 0.8
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(p, global_position, goal)
		var between: bool = p.distance_to(closest) < 1.2 and p.distance_to(goal) > 2.6
		if between or p.distance_to(global_position) < 3.6:
			other.cam_hide = 0.2
