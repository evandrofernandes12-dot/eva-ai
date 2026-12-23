class_name KartController
extends CharacterBody3D
## Física arcade de kart (CharacterBody3D): aceleração, curva, drift com mini-turbo, off-road,
## itens e efeitos. As entradas (in_*) vêm do teclado (is_player) ou do KartAI.
## Convenção: a frente do kart é -Z; steer > 0 = direita.

signal item_changed(item: int)
signal item_roll_started
signal boosted(power: float)
signal spun_out
signal drift_started
signal drift_boost_released(level: int)
signal hit_wall(impact: float)
signal bumped
signal item_used(type: int)
signal rival_hit

const GRAVITY: float = 30.0
const DRIFT_LEVEL_TIMES: Array[float] = [0.8, 1.7, 2.8]
const DRIFT_BOOST_TIMES: Array[float] = [0.8, 1.3, 1.9]
const KART_RADIUS: float = 1.9

@export var stats: RacerStats
@export var is_player: bool = false
## Online: kart controlado por outro jogador/IA do anfitrião (só recebe estado pela rede).
var is_remote: bool = false
var is_human: bool = false     # pessoa (local ou pela rede); false = bot
var racer_name: String = ""    # nome mostrado no ranking e no resultado
var net_slot: int = 0
var eliminated: bool = false   # fora da Batalha de Balões
var offroad_factor: float = 0.55
var _net_timer: float = 0.0
var _net_has: bool = false
var _net_pos: Vector3 = Vector3.ZERO
var _net_vel: Vector3 = Vector3.ZERO
var _net_rot: float = 0.0
var _net_speed: float = 0.0
var _net_steer: float = 0.0
var _net_age: float = 0.0      # segundos desde o último estado recebido
const NET_INTERVAL: float = 1.0 / 15.0
const NET_FLOATS: int = 10
var _item_counter: int = 0
var _mood_t: float = 0.0

# ---- Entradas (preenchidas pelo jogador ou pela IA)
var in_throttle: float = 0.0
var in_brake: float = 0.0
var in_steer: float = 0.0
var in_drift: bool = false
var controls_locked: bool = true

# ---- Estado de movimento
var speed: float = 0.0
var speed_mult: float = 1.0 # rubber band / habilidade da IA
var boost_timer: float = 0.0
var boost_power: float = 0.0
var spin_timer: float = 0.0
var invuln_timer: float = 0.0
var bump_cooldown: float = 0.0
var offroad: bool = false

# ---- Drift
var drifting: bool = false
var drift_dir: float = 0.0
var drift_time: float = 0.0
var drift_level: int = 0

# ---- Itens
var held_item: int = ItemDefs.Type.NONE
var item_rolling: bool = false
var _roll_timer: float = 0.0

# ---- Corrida
var path: TrackPath
var path_idx: int = -1
var path_dist: float = 0.0
var lateral: float = 0.0
var race_progress: float = -1.0 # em voltas (fração); < 0 = antes da linha de largada
var laps_completed: int = 0
var current_lap: int = 1
var place: int = 1
var finished: bool = false
var finish_time: float = 0.0
var best_lap: float = INF

@onready var visuals: KartVisuals = $Visuals


func _ready() -> void:
	add_to_group("karts")
	collision_layer = 4 # karts
	collision_mask = 3  # mundo + paredes
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	if NetworkManager.is_headless():
		visuals = null # servidor: só a física
	elif stats != null and visuals != null:
		visuals.build(stats)
		if is_remote and is_human:
			_add_name_tag()


## Nome do amigo flutuando sobre o kart (online).
func _add_name_tag() -> void:
	var tag := Label3D.new()
	tag.text = racer_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 56
	tag.pixel_size = 0.009
	tag.outline_size = 14
	tag.modulate = Color(1.0, 0.95, 0.6)
	tag.position = Vector3(0, 3.0, 0)
	add_child(tag)


func shown_name() -> String:
	return racer_name if racer_name != "" else stats.display_name


func _exit_tree() -> void:
	if is_player:
		AudioManager.set_engine(0.0, false)


func speed_kmh() -> float:
	return absf(speed) * 3.6


# ===================================================================== entrada

func _gather_input() -> void:
	if not is_player:
		return
	in_throttle = Input.get_action_strength("accelerate")
	in_brake = Input.get_action_strength("brake")
	in_steer = Input.get_axis("steer_left", "steer_right")
	in_drift = Input.is_action_pressed("drift")
	if Input.is_action_just_pressed("use_item"):
		use_item()
	if Input.is_action_just_pressed("reset_kart"):
		reset_to_track()


# ===================================================================== loop principal

func _physics_process(delta: float) -> void:
	if stats == null:
		return
	if is_remote:
		_remote_step(delta)
		return
	if eliminated:
		speed = 0.0
		velocity = Vector3.ZERO
		return
	_gather_input()
	_update_timers(delta)
	_update_track_position()

	var spinning: bool = spin_timer > 0.0
	var can_drive: bool = not controls_locked and not spinning
	var throttle: float = in_throttle if can_drive else 0.0
	var brake: float = in_brake if can_drive else 0.0
	var steer: float = in_steer if can_drive else 0.0
	if finished and is_player:
		throttle = 0.0
		brake = 0.35 if speed > 0.5 else 0.0 # freia sem engatar a ré
		steer = 0.0

	# ---- velocidade máxima atual
	var top: float = stats.max_speed * speed_mult
	if offroad:
		top *= offroad_factor
	if boost_timer > 0.0:
		top += boost_power

	# ---- aceleração / freio
	var accel: float = stats.acceleration * lerpf(1.0, 0.35, clampf(absf(speed) / maxf(top, 1.0), 0.0, 1.0))
	if boost_timer > 0.0:
		accel *= 3.0
	if throttle > 0.0:
		speed = move_toward(speed, top, accel * throttle * delta)
	elif brake > 0.0:
		if speed > 0.5:
			speed = move_toward(speed, 0.0, 38.0 * brake * delta)
		else:
			speed = move_toward(speed, -top * 0.3, accel * brake * delta)
	else:
		speed = move_toward(speed, 0.0, 6.0 * delta)
	if spinning:
		speed = move_toward(speed, 0.0, 16.0 * delta)
	if speed > top:
		speed = move_toward(speed, top, 25.0 * delta)

	# ---- drift
	_update_drift(delta, steer, can_drive)

	# ---- rotação (curva)
	var speed_ratio: float = clampf(absf(speed) / (stats.max_speed * 0.4), 0.0, 1.0)
	var dir_sign: float = 1.0 if speed >= 0.0 else -1.0
	var turn: float
	if drifting:
		var s: float = clampf(drift_dir * 0.9 + steer * 0.7, -1.6, 1.6)
		turn = stats.handling * 0.85 * s * speed_ratio
	else:
		var hi_speed_penalty: float = 1.0 - 0.25 * clampf(speed / maxf(stats.max_speed, 1.0), 0.0, 1.0)
		turn = stats.handling * steer * speed_ratio * dir_sign * hi_speed_penalty
	rotation.y -= turn * delta

	# ---- velocidade horizontal com aderência (derrapagem no drift)
	var fwd: Vector3 = -global_transform.basis.z
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var target_v: Vector3 = fwd * speed
	var grip: float = 9.0
	if drifting:
		target_v = fwd.rotated(Vector3.UP, drift_dir * 0.45) * speed
		grip = 4.0
	elif spinning:
		grip = 2.0
	elif offroad:
		grip = 6.0
	hv = hv.lerp(target_v, clampf(grip * delta, 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta

	_separate_from_karts()

	var before: Vector3 = hv
	move_and_slide()
	_handle_collisions(before)

	# ---- visuais e áudio
	_update_mood(delta)
	if visuals != null:
		visuals.update_visuals(delta, speed, steer, drifting, drift_dir, drift_level,
			boost_timer > 0.0, spinning, offroad, stats.max_speed)
	if is_player:
		AudioManager.set_engine(absf(speed) / (stats.max_speed + 8.0), not controls_locked or speed > 1.0)
	_net_send(delta)


func _update_timers(delta: float) -> void:
	if boost_timer > 0.0:
		boost_timer -= delta
		if boost_timer <= 0.0:
			boost_power = 0.0
	if spin_timer > 0.0:
		spin_timer -= delta
	if invuln_timer > 0.0:
		invuln_timer -= delta
	if bump_cooldown > 0.0:
		bump_cooldown -= delta
	if item_rolling:
		_roll_timer -= delta
		if _roll_timer <= 0.0:
			item_rolling = false
			var total: int = get_tree().get_nodes_in_group("karts").size()
			held_item = ItemDefs.roll(place, total)
			item_changed.emit(held_item)


func _update_track_position() -> void:
	if path == null:
		return
	var info: Dictionary = path.locate(global_position, path_idx)
	path_idx = int(info["idx"])
	path_dist = float(info["dist"])
	lateral = float(info["lateral"])
	offroad = absf(lateral) > path.half_width


## Posiciona o kart na pista (busca global). Chamado no spawn.
func refresh_path_position() -> void:
	if path == null:
		return
	path_idx = -1
	_update_track_position()


# ===================================================================== drift

func _update_drift(delta: float, steer: float, can_drive: bool) -> void:
	if not drifting:
		if in_drift and can_drive and absf(steer) > 0.3 and speed > stats.max_speed * 0.5 and is_on_floor():
			drifting = true
			drift_dir = signf(steer)
			drift_time = 0.0
			drift_level = 0
			velocity.y = 4.0 # pulinho de início
			drift_started.emit()
		return
	if not in_drift or speed < stats.max_speed * 0.3 or not can_drive:
		_end_drift()
		return
	drift_time += delta
	var lvl: int = 0
	for i in DRIFT_LEVEL_TIMES.size():
		if drift_time >= DRIFT_LEVEL_TIMES[i]:
			lvl = i + 1
	if lvl > drift_level:
		drift_level = lvl
		if is_player:
			AudioManager.play_sfx("tick", 0.0, 1.0 + 0.2 * float(lvl))


func _end_drift() -> void:
	if not drifting:
		return
	drifting = false
	if drift_level > 0:
		var idx: int = drift_level - 1
		apply_boost(7.0 + 3.0 * float(drift_level), DRIFT_BOOST_TIMES[idx] * stats.drift_boost)
		drift_boost_released.emit(drift_level)
	drift_level = 0
	drift_time = 0.0


# ===================================================================== colisões

func _handle_collisions(before: Vector3) -> void:
	for i in get_slide_collision_count():
		var col: KinematicCollision3D = get_slide_collision(i)
		var n: Vector3 = col.get_normal()
		if n.y < 0.5:
			var impact: float = maxf(0.0, -before.dot(n))
			if impact > 2.0:
				speed *= clampf(1.0 - impact / maxf(absf(speed), 1.0) * 0.8, 0.3, 1.0)
				hit_wall.emit(impact)
				if is_player and impact > 6.0:
					AudioManager.play_sfx("hit", -4.0)


## Colisão suave entre karts (evita travar um no outro): separa e troca um pouco de velocidade.
func _separate_from_karts() -> void:
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == self or other.eliminated:
			continue
		var d: Vector3 = global_position - other.global_position
		d.y = 0.0
		var dist: float = d.length()
		if dist < KART_RADIUS and dist > 0.001:
			global_position += d / dist * (KART_RADIUS - dist) * 0.5
			if dist < KART_RADIUS * 0.85 and bump_cooldown <= 0.0:
				bump_cooldown = 0.35
				var other_share: float = other.stats.weight / (stats.weight + other.stats.weight)
				speed *= 1.0 - 0.12 * other_share
				bumped.emit()
				if visuals != null:
					visuals.react_bump()
				if is_player or other.is_player:
					AudioManager.play_sfx("hit", -8.0, 1.4)


# ===================================================================== itens e efeitos

func begin_item_roll() -> void:
	if held_item != ItemDefs.Type.NONE or item_rolling:
		return
	item_rolling = true
	_roll_timer = 1.0
	item_roll_started.emit()


func use_item() -> void:
	if held_item == ItemDefs.Type.NONE or controls_locked or spin_timer > 0.0:
		return
	var it: int = held_item
	held_item = ItemDefs.Type.NONE
	item_changed.emit(ItemDefs.Type.NONE)
	item_used.emit(it)
	var net_id: int = -1
	if NetworkManager.active:
		_item_counter += 1
		net_id = net_slot * 1000 + _item_counter
		var gm: Node = get_tree().current_scene
		if gm != null and gm.has_method("send_net") and it != ItemDefs.Type.SANDUICHE and is_multiplayer_authority():
			gm.call("send_net", "item", net_slot, [it, net_id])
	ItemDefs.spawn(self, it, net_id)


func apply_boost(power: float, duration: float) -> void:
	boost_power = maxf(boost_power, power)
	boost_timer = maxf(boost_timer, duration)
	speed = maxf(speed, stats.max_speed * 0.6)
	boosted.emit(power)
	if is_player:
		AudioManager.play_sfx("boost")


func spin_out(duration: float = 1.2) -> void:
	if spin_timer > 0.0 or invuln_timer > 0.0 or finished:
		return
	spin_timer = duration
	invuln_timer = duration + 1.2
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	boost_power = 0.0
	speed *= 0.35
	spun_out.emit()
	if is_player:
		AudioManager.play_sfx("spin")


func reset_to_track() -> void:
	if path == null:
		return
	var tangent: Vector3 = path.tangent_at(path_dist)
	var p: Vector3 = path.point_at(path_dist) + Vector3(0.0, 0.3, 0.0)
	global_transform = Transform3D(Basis.looking_at(tangent, Vector3.UP), p)
	velocity = Vector3.ZERO
	speed = 0.0
	drifting = false
	drift_level = 0
	spin_timer = 0.0
	path_idx = -1
	_update_track_position()


# ===================================================================== rede (online)

## Estado compacto do kart: [slot, x, y, z, rotação, velocidade, direção, bits, vx, vz].
func net_payload() -> PackedFloat32Array:
	var bits: int = drift_level * 16
	if drifting:
		bits += 1
	if drift_dir > 0.0:
		bits += 2
	if boost_timer > 0.0:
		bits += 4
	if spin_timer > 0.0:
		bits += 8
	return PackedFloat32Array([float(net_slot), global_position.x, global_position.y, global_position.z,
		rotation.y, speed, in_steer, float(bits), velocity.x, velocity.z])


## O jogador envia o próprio kart 15x/s. Os bots vão no pacote único do servidor (GameManager).
func _net_send(delta: float) -> void:
	if not NetworkManager.active or is_remote or not is_player or multiplayer.is_server():
		return
	_net_timer -= delta
	if _net_timer > 0.0:
		return
	_net_timer = NET_INTERVAL
	var gm: Node = get_tree().current_scene
	if gm != null and gm.has_method("send_state"):
		gm.call("send_state", net_payload())


## d = pacote com vários karts; `at` = onde começa este kart.
func apply_net_state(d: PackedFloat32Array, at: int = 0) -> void:
	if not is_remote:
		return
	_net_pos = Vector3(d[at + 1], d[at + 2], d[at + 3])
	_net_rot = d[at + 4]
	_net_speed = d[at + 5]
	_net_steer = d[at + 6]
	var bits: int = int(d[at + 7])
	drifting = bits & 1 != 0
	drift_dir = 1.0 if bits & 2 != 0 else -1.0
	boost_timer = 0.3 if bits & 4 != 0 else 0.0
	spin_timer = 0.3 if bits & 8 != 0 else 0.0
	drift_level = bits >> 4
	_net_vel = Vector3(d[at + 8], 0.0, d[at + 9])
	_net_age = 0.0
	if not _net_has or global_position.distance_to(_net_pos) > 25.0:
		_net_has = true
		global_position = _net_pos
		rotation.y = _net_rot


## Interpola o kart remoto até o último estado recebido (sem física local).
func _remote_step(delta: float) -> void:
	if eliminated or not _net_has:
		return
	_net_age += delta
	# prevê o movimento só por um instante; sem notícias, o kart para em vez de fugir da pista
	if _net_age < 0.25:
		_net_pos += _net_vel * delta
	else:
		_net_speed = move_toward(_net_speed, 0.0, 40.0 * delta)
		boost_timer = 0.0
		drifting = false
	var t: float = clampf(delta * 12.0, 0.0, 1.0)
	global_position = global_position.lerp(_net_pos, t)
	rotation.y = lerp_angle(rotation.y, _net_rot, t)
	speed = _net_speed
	_update_track_position()
	_update_mood(delta)
	if visuals != null:
		visuals.update_visuals(delta, speed, _net_steer, drifting, drift_dir, drift_level,
			boost_timer > 0.0, spin_timer > 0.0, offroad, stats.max_speed)


# ===================================================================== humor do piloto (animações)

## Comemora depois da chegada e dá uma olhada para trás quando um rival encosta.
func _update_mood(delta: float) -> void:
	if visuals == null:
		return
	visuals.celebrating = finished
	_mood_t -= delta
	if _mood_t > 0.0:
		return
	_mood_t = 0.25
	var fwd: Vector3 = -global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var found: bool = false
	var side_sign: float = 1.0
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == self or other.eliminated:
			continue
		var rel: Vector3 = other.global_position - global_position
		rel.y = 0.0
		var dist: float = rel.length()
		if dist > 0.5 and dist < 11.0 and rel.dot(fwd) < -1.0:
			found = true
			side_sign = 1.0 if rel.dot(right) < 0.0 else -1.0
			break
	visuals.look_back = found
	visuals.look_side = side_sign
