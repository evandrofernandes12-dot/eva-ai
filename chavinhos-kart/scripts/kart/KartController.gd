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
signal jumped
signal start_boosted(level: int)
signal warped # passou por um Mini-Portal
signal power_used(id: String)
signal power_filled
signal attacked # um ataque pegou neste kart
signal notice(text: String, color: Color) # aviso para quem dirige este kart

const GRAVITY: float = 30.0
const DRIFT_LEVEL_TIMES: Array[float] = [0.8, 1.7, 2.8]
const DRIFT_BOOST_TIMES: Array[float] = [0.8, 1.3, 1.9]
const KART_RADIUS: float = 1.9
const DRAFT_REACH: float = 13.0    # vácuo: até esta distância do kart da frente
const DRAFT_NEED: float = 1.1      # segundos colado para ganhar o impulso
const TRICK_TIME: float = 0.5
const TRACK_MASK: int = 99         # mundo + paredes + barreira invisível acima dos muros + obstáculos
const OBSTACLE_LAYER: int = 64
const POWER_FILL: float = 46.0     # segundos para encher o medidor do poder sem nenhum bônus
## Largada turbo: segundos com o acelerador apertado na hora do VAI (apertar no "1" = ideal).
const START_PERFECT: Vector2 = Vector2(0.1, 1.05)
const START_GOOD: float = 1.6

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
var frozen: bool = false           # o rodopio atual é gelo (Bola de Neve)
var shield_timer: float = 0.0      # Escudo Rúnico: protege do próximo ataque
var slow_timer: float = 0.0        # Relógio do Tempo
var sticky_timer: float = 0.0      # Gosma da Runa
var draft_time: float = 0.0        # há quanto tempo está no vácuo de alguém
var _draft_cd: float = 0.0
var trick_timer: float = 0.0       # girando no ar (manobra)
var _tricked: bool = false
var _drift_held: bool = false
var offroad: bool = false

# ---- Empurrão, pulo e largada
var _push: Vector3 = Vector3.ZERO  # empurrão de batida, some aos poucos
var airborne: bool = false         # no ar depois de uma rampa
var _pad_cd: float = 0.0
var start_hold: float = 0.0        # tempo com o acelerador apertado antes da largada
var cam_hide: float = 0.0          # > 0: está tapando a câmera do jogador, fica invisível

# ---- Drift
var drifting: bool = false
var drift_dir: float = 0.0
var drift_time: float = 0.0
var drift_level: int = 0

# ---- Itens
var held_item: int = ItemDefs.Type.NONE
var item_rolling: bool = false
var _roll_timer: float = 0.0

var spare_item: int = ItemDefs.Type.NONE # guardado atrás do item da mão (Truque da Vovó)

# ---- Poder do piloto (PowerDefs e PilotPower)
var power_id: String = ""
var power_charge: float = 0.25     # 1 = pronto
var power_shots: int = 0           # usos que sobram
var power_mode: String = ""        # poder que está mudando o jeito do kart agora
var power_hide: bool = false       # dentro da pedra ou do ovo
var scare_timer: float = 0.0       # Rugido do T-Rex
var sand_timer: float = 0.0        # Tempestade de Areia
var slip_timer: float = 0.0        # Pista de Gelo
var _slip_dir: float = 1.0
var lift_timer: float = 0.0        # Abdução: no ar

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

# ---- Buracos das pistas secretas
var _fall_t: float = 0.0           # > 0: caindo
var _hole_free: float = 0.0        # > 0: acabou de voltar, passa por cima dos buracos
var _fall_back: float = 0.0        # onde volta para a pista

@onready var visuals: KartVisuals = $Visuals
var effects: KartEffects


func _ready() -> void:
	add_to_group("karts")
	collision_layer = 4 # karts
	collision_mask = TRACK_MASK
	if power_id == "" and stats != null:
		power_id = stats.id
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	if NetworkManager.is_headless():
		visuals = null # servidor: só a física
	elif stats != null and visuals != null:
		visuals.build(stats)
		effects = KartEffects.new()
		add_child(effects)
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
	if not is_player or Global.rehearsal == "filme":
		return
	in_throttle = Input.get_action_strength("accelerate")
	in_brake = Input.get_action_strength("brake")
	in_steer = Input.get_axis("steer_left", "steer_right")
	in_drift = Input.is_action_pressed("drift")
	if controls_locked:
		start_hold = start_hold + get_physics_process_delta_time() if in_throttle > 0.0 else 0.0
	if finished and path != null:
		_autopilot()
	if Global.rehearsal == "itens" and path != null and not controls_locked:
		_autopilot()
		in_throttle = 1.0
	if Input.is_action_just_pressed("use_item"):
		use_item()
	if Input.is_action_just_pressed("use_power"):
		use_power()
	if Input.is_action_just_pressed("reset_kart"):
		reset_to_track()


## Depois da chegada o kart segue a pista sozinho, em passeio, em vez de ir para a parede.
func _autopilot() -> void:
	var target: Vector3 = path.point_at(path_dist + 14.0 + absf(speed) * 0.4) + path.right_at(path_dist + 14.0) * clampf(lateral, -5.0, 5.0)
	in_steer = clampf(angle_to(target) * 1.8, -1.0, 1.0)
	in_throttle = 1.0 if speed < stats.max_speed * 0.6 else 0.0
	in_brake = 0.0
	in_drift = false


## Ângulo até um ponto (positivo = direita).
func angle_to(target: Vector3) -> float:
	var to: Vector3 = target - global_position
	var b: Basis = global_transform.basis
	return atan2(to.dot(b.x), to.dot(-b.z))


## VAI! Libera o kart e dá o turbo de quem acelerou na hora certa.
func release_start() -> void:
	controls_locked = false
	var level: int = 0
	if start_hold >= START_PERFECT.x and start_hold <= START_PERFECT.y:
		level = 2
	elif start_hold > START_PERFECT.y and start_hold <= START_GOOD:
		level = 1
	if level > 0:
		speed = maxf(speed, 6.0 * float(level))
		apply_boost(5.0 + 3.0 * float(level), 0.5 + 0.45 * float(level))
		start_boosted.emit(level)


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
	_update_power(delta)
	if _fall_t > 0.0:
		_fall_step(delta)
		return
	var prev_dist: float = path_dist
	_update_track_position()
	if path != null and path.wall_limit > 0.0 and absf(lateral) > path.wall_limit + 1.5:
		reset_to_track() # passou do muro de algum jeito: volta para a pista

	var spinning: bool = spin_timer > 0.0
	var can_drive: bool = not controls_locked and not spinning and lift_timer <= 0.0
	var throttle: float = in_throttle if can_drive else 0.0
	var brake: float = in_brake if can_drive else 0.0
	var steer: float = in_steer if can_drive else 0.0
	if finished and is_player and path == null:
		throttle = 0.0
		brake = 0.35 if speed > 0.5 else 0.0 # freia sem engatar a ré
		steer = 0.0

	# ---- velocidade máxima atual
	var top: float = stats.max_speed * speed_mult
	if offroad and power_mode != "ugo":
		top *= offroad_factor
	if slow_timer > 0.0:
		top *= 0.55
	if scare_timer > 0.0:
		top *= 0.45
	if sand_timer > 0.0:
		top *= 0.82
	if slip_timer > 0.0:
		top *= 0.75
	if sticky_timer > 0.0:
		top *= 0.35
	elif boost_timer > 0.0:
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
	if lift_timer > 0.0:
		speed = move_toward(speed, 5.0, 30.0 * delta)
	if speed > top:
		speed = move_toward(speed, top, 25.0 * delta)

	# ---- drift, manobra e vácuo
	_update_trick(delta)
	_update_drift(delta, steer, can_drive)
	_update_draft(delta)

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
	if power_mode == "cometa":
		turn *= 0.55 # rápido demais para fazer a curva
	if slip_timer > 0.0:
		turn = turn * 0.35 + _slip_dir * 1.1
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
	if slip_timer > 0.0:
		grip = 0.9
	hv = hv.lerp(target_v, clampf(grip * delta, 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * (path.gravity if path != null else 1.0) * delta
	if path == null and is_on_floor() and global_position.y > 1.0 and power_mode == "" and velocity.y <= 0.0:
		velocity.y = 6.0 # Batalha: pousou em cima de uma construção (Ovo, Abdução); quica para fora
		_push = -global_transform.basis.z * 13.0
	if lift_timer > 0.0:
		var ground: float = path.floor_y(path_dist, lateral) if path != null else 0.0
		velocity.y = clampf((ground + 4.2 - global_position.y) * 5.0, -6.0, 9.0)
	_track_features(prev_dist, delta)
	if path != null and not path.hazards.is_empty() and not controls_locked and not finished:
		_check_hazards()

	_separate_from_karts()
	collision_mask = TRACK_MASK - OBSTACLE_LAYER if power_mode in ["ugo", "trixie"] else TRACK_MASK

	var before: Vector3 = hv
	velocity += _push
	move_and_slide()
	velocity -= _push
	_push = _push.lerp(Vector3.ZERO, clampf(delta * 4.5, 0.0, 1.0))
	_handle_collisions(before)
	_slide_on_wall(delta)

	# ---- visuais e áudio
	_update_mood(delta)
	_update_look(delta)
	if visuals != null:
		visuals.update_visuals(delta, speed, steer, drifting, drift_dir, drift_level,
			boost_timer > 0.0, spinning and not frozen, offroad, stats.max_speed)
	if is_player:
		AudioManager.set_engine(absf(speed) / (stats.max_speed + 8.0), not controls_locked or speed > 1.0)
	_net_send(delta)


## Faixas de turbo e pulo da rampa.
func _track_features(prev_dist: float, delta: float) -> void:
	_pad_cd -= delta
	if path == null:
		return
	if airborne and is_on_floor() and velocity.y <= 0.0:
		airborne = false
		if _tricked: # manobra no ar: turbo maior no pouso
			_charge(0.1)
			apply_boost(10.0, 1.3)
			notice.emit("MANOBRA!", Color(0.6, 1.0, 0.5))
		else:
			apply_boost(6.0, 0.6) # pouso
	if _pad_cd <= 0.0 and is_on_floor() and speed > 4.0 and spin_timer <= 0.0:
		for p in path.pads:
			var along: float = path.signed_delta(float(p["d"]), path_dist)
			if along >= 0.0 and along <= TrackPath.PAD_LENGTH and absf(lateral - float(p["lat"])) < TrackPath.PAD_HALF_WIDTH + 0.4:
				_pad_cd = 1.0
				apply_boost(9.0, 1.0)
	if path.slide >= 0.0 and speed > 4.0 and global_position.y > TrackPath.SLIDE_HEIGHT * 0.7:
		var crest: float = path.slide + TrackPath.SLIDE_UP + TrackPath.SLIDE_TOP
		if path.signed_delta(prev_dist, crest) > 0.0 and path.signed_delta(path_dist, crest) <= 0.0:
			apply_boost(9.0, 1.6) # desceu o tobogã: ganha embalo
	if speed > 12.0 and global_position.y > TrackPath.RAMP_HEIGHT * 0.5 and not airborne:
		for r in path.ramps:
			var lip: float = r + TrackPath.RAMP_LENGTH
			if path.signed_delta(prev_dist, lip) > 0.0 and path.signed_delta(path_dist, lip) <= 0.0:
				velocity.y = 4.0 + speed * 0.17
				airborne = true
				jumped.emit()
				if is_player:
					AudioManager.play_sfx("throw", 0.0, 0.6)


## Perigos das pistas secretas: rodar, quicar na gelatina ou cair no buraco.
func _check_hazards() -> void:
	var y: float = global_position.y
	for h: Dictionary in path.hazards:
		if not path.hazard_hits(h, path.clock, path_dist, lateral):
			continue
		match str(h["ef"]):
			"giro":
				if power_mode == "ugo":
					continue
				if y < (6.0 if str(h["vis"]) in ["trem", "rex", "gato", "tentaculo"] else 2.2):
					spin_out(1.2)
			"pulo":
				if y < 1.3 and velocity.y <= 0.5 and speed > 4.0:
					velocity.y = 12.0
					airborne = true
					jumped.emit()
					if is_player:
						AudioManager.play_sfx("boing")
			"buraco":
				if y < 0.7 and velocity.y <= 0.5 and _hole_free <= 0.0:
					_fall_t = 1.1
					_fall_back = float(h["d"]) - float(h.get("o", 0.0)) - 7.0
					drifting = false
					drift_level = 0
					boost_timer = 0.0
					velocity.y = 0.0
					spun_out.emit()
					if is_player:
						AudioManager.play_sfx("queda")
					return


func _fall_step(delta: float) -> void:
	_fall_t -= delta
	velocity.y -= GRAVITY * delta
	global_position += Vector3(velocity.x * 0.45, velocity.y, velocity.z * 0.45) * delta
	if _fall_t <= 0.0:
		path_dist = fposmod(_fall_back, path.length)
		reset_to_track()
		speed = stats.max_speed * 0.45
		invuln_timer = 2.6
		_hole_free = 2.6
	if visuals != null:
		visuals.pitch = -0.7 if _fall_t > 0.0 else 0.0
		visuals.visible = true
		visuals.update_visuals(delta, speed, 0.0, false, 0.0, 0, false, false, false, stats.max_speed)
	_net_send(delta)


## Aparência: inclina na rampa, pisca enquanto está protegido e some se tapar a câmera.
func _update_look(delta: float) -> void:
	cam_hide -= delta
	if visuals == null:
		return
	var pitch: float = 0.0
	if path != null and global_position.y > 0.15 and not airborne and path.floor_y(path_dist, lateral) > 0.0:
		pitch = atan((path.surface_y(path_dist + 0.8) - path.surface_y(path_dist - 0.8)) / 1.6)
		if pitch < -0.35: # ponta da rampa
			pitch = atan(TrackPath.RAMP_HEIGHT / TrackPath.RAMP_LENGTH)
	elif airborne:
		pitch = clampf(velocity.y * 0.03, -0.22, 0.25)
	visuals.pitch = pitch
	var blink: bool = invuln_timer > 0.0 and spin_timer <= 0.0 and int(Time.get_ticks_msec() / 90) % 2 == 0
	if lift_timer > 0.0:
		visuals.pitch = 0.25 * sin(lift_timer * 7.0)
	visuals.visible = cam_hide <= 0.0 and not blink and not power_hide
	visuals.trick = 1.0 - trick_timer / TRICK_TIME if trick_timer > 0.0 else 0.0
	if effects != null:
		effects.visible = cam_hide <= 0.0
		effects.step(delta, self)


func _update_timers(delta: float) -> void:
	if boost_timer > 0.0:
		boost_timer -= delta
		if boost_timer <= 0.0:
			boost_power = 0.0
	if spin_timer > 0.0:
		spin_timer -= delta
		if spin_timer <= 0.0:
			frozen = false
	shield_timer = maxf(shield_timer - delta, 0.0)
	slow_timer = maxf(slow_timer - delta, 0.0)
	scare_timer = maxf(scare_timer - delta, 0.0)
	sand_timer = maxf(sand_timer - delta, 0.0)
	slip_timer = maxf(slip_timer - delta, 0.0)
	lift_timer = maxf(lift_timer - delta, 0.0)
	sticky_timer = maxf(sticky_timer - delta, 0.0)
	if invuln_timer > 0.0:
		invuln_timer -= delta
	_hole_free -= delta
	if bump_cooldown > 0.0:
		bump_cooldown -= delta
	if item_rolling:
		_roll_timer -= delta
		if _roll_timer <= 0.0:
			item_rolling = false
			var total: int = get_tree().get_nodes_in_group("karts").size()
			var rockets: float = 5.0 if is_player and Global.mode == Global.Mode.CHALLENGE and str(Global.challenge.get("type", "")) == "rockets" else 0.0
			held_item = ItemDefs.roll(place, total, path == null, rockets)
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
				_push = Vector3.ZERO
				hit_wall.emit(impact)
				if is_player and impact > 6.0:
					AudioManager.play_sfx("hit", -4.0)


## Encostado na parede: a velocidade passa a ser a real e o bico vira aos poucos para o lado
## em que dá para seguir, em vez de o kart ficar grudado.
var _dodge_side: float = 0.0
var _dodge_t: float = 0.0
var _blocked_t: float = 0.0

func _slide_on_wall(delta: float) -> void:
	var moved: Vector3 = get_real_velocity()
	if speed > 5.0 and spin_timer <= 0.0 and path != null and Vector2(moved.x, moved.z).length() < 1.5:
		_blocked_t += delta # acelera e não anda, mesmo sem a física avisar a batida
		if _blocked_t > 0.15:
			speed = 4.0
			var way: float = path.way_around(path_dist, lateral)
			_push = path.right_at(path_dist) * (way if way != 0.0 else -signf(lateral)) * 7.0 - path.tangent_at(path_dist) * 3.0
			_blocked_t = 0.0
			return
	else:
		_blocked_t = 0.0
	if not is_on_wall() or speed < 0.5 or spin_timer > 0.0:
		return
	var n: Vector3 = get_wall_normal()
	n.y = 0.0
	if n.length() < 0.1:
		return
	n = n.normalized()
	var fwd: Vector3 = -global_transform.basis.z
	if fwd.dot(n) > -0.05:
		return # já está saindo da parede
	var real: Vector3 = get_real_velocity()
	speed = move_toward(speed, minf(speed, Vector2(real.x, real.z).length() + 1.0), 40.0 * delta)
	_dodge_t -= delta
	if path != null and path.tangent_at(path_dist).dot(n) < -0.5:
		if _dodge_t <= 0.0:
			_dodge_side = path.way_around(path_dist, lateral)
		if _dodge_side != 0.0: # de frente em pedra, tora ou poste: escolhe um lado e escorrega até passar
			_dodge_t = 0.6
			var right: Vector3 = path.right_at(path_dist)
			_push = right * _dodge_side * 7.0
			var out: Vector3 = (path.tangent_at(path_dist) + right * _dodge_side * 0.5).normalized()
			rotation.y += clampf(fwd.signed_angle_to(out, Vector3.UP), -2.2 * delta, 2.2 * delta)
			return
	var along: Vector3 = fwd - n * fwd.dot(n)
	if path != null and along.length() < 0.35: # quase de frente: escolhe o sentido da corrida
		var tangent: Vector3 = path.tangent_at(path_dist)
		along = tangent - n * tangent.dot(n)
	if along.length() < 0.05:
		return
	var goal: Vector3 = (along.normalized() + n * 0.12).normalized()
	var ang: float = fwd.signed_angle_to(goal, Vector3.UP)
	rotation.y += clampf(ang, -2.2 * delta, 2.2 * delta)


## Velocidade real (nos karts remotos vem da rede).
func move_velocity() -> Vector3:
	return _net_vel if is_remote else Vector3(velocity.x, 0.0, velocity.z)


func mass() -> float:
	return stats.weight * (5.0 if power_mode in ["ugo", "brunhild"] else 1.0)


## Batida entre karts: separa e empurra. O mais leve vai mais longe; quem está no turbo bate mais forte.
## Cada kart calcula só o próprio empurrão (online, cada aparelho cuida do seu).
func _separate_from_karts() -> void:
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == self or other.eliminated or power_mode == "kenzo" or other.power_mode == "kenzo":
			continue
		var d: Vector3 = global_position - other.global_position
		if absf(d.y) > 1.3:
			continue # um está pulando por cima do outro
		d.y = 0.0
		var dist: float = d.length()
		if dist < KART_RADIUS and dist > 0.001:
			var away: Vector3 = d / dist
			var share: float = other.mass() / (mass() + other.mass())
			global_position += away * (KART_RADIUS - dist) * share
			if dist < KART_RADIUS * 0.95 and bump_cooldown <= 0.0:
				bump_cooldown = 0.35
				var closing: float = clampf((other.move_velocity() - move_velocity()).dot(away), 0.0, 20.0)
				var force: float = (3.0 + closing) * share * 1.6
				if other.boost_timer > 0.0:
					force *= 1.5
				_push = (_push + away * force).limit_length(14.0)
				speed *= 1.0 - 0.12 * share
				bumped.emit()
				if visuals != null:
					visuals.react_bump()
				if is_player or other.is_player:
					AudioManager.play_sfx("hit", -8.0 + minf(closing * 0.6, 6.0), 1.4)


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
	held_item = spare_item
	spare_item = ItemDefs.Type.NONE
	item_changed.emit(held_item)
	item_used.emit(it)
	var net_id: int = -1
	if NetworkManager.active:
		_item_counter += 1
		net_id = net_slot * 1000 + _item_counter
		var gm: Node = get_tree().current_scene
		if gm != null and gm.has_method("send_net") and is_multiplayer_authority():
			gm.call("send_net", "item", net_slot, [it, net_id])
	ItemDefs.spawn(self, it, net_id)


func apply_boost(power: float, duration: float) -> void:
	boost_power = maxf(boost_power, power)
	boost_timer = maxf(boost_timer, duration)
	speed = maxf(speed, stats.max_speed * 0.6)
	boosted.emit(power)
	if is_player:
		AudioManager.play_sfx("boost")


## O ataque não pega? (já atingido, protegido ou com escudo, que se gasta aqui)
func _blocks_attack() -> bool:
	if spin_timer > 0.0 or invuln_timer > 0.0 or finished or lift_timer > 0.0 or power_mode == "trixie":
		return true
	if shield_timer <= 0.0:
		attacked.emit()
		return false
	shield_timer = 0.0
	invuln_timer = 0.8
	notice.emit("O ESCUDO PROTEGEU!", Color(0.5, 0.9, 1.0))
	ItemBase.burst(self, global_position, Color(0.5, 0.9, 1.0), 30)
	if is_player:
		AudioManager.play_sfx("vidro")
	return true


## Rodopia (ou congela, com `ice`). Devolve false se não pegou.
func spin_out(duration: float = 1.2, ice: bool = false) -> bool:
	if _blocks_attack():
		return false
	spin_timer = duration
	frozen = ice
	invuln_timer = duration + 1.2
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	boost_power = 0.0
	speed *= 0.35
	spun_out.emit()
	if is_player:
		AudioManager.play_sfx("spin")
		if ice:
			notice.emit("CONGELOU!", Color(0.7, 0.95, 1.0))
	return true


## Relógio do Tempo de um rival.
func slow_down(duration: float) -> bool:
	if _blocks_attack():
		return false
	slow_timer = duration
	notice.emit("TEMPO LENTO!", Color(0.5, 0.95, 1.0))
	return true


## Pisou na Gosma da Runa. Na batalha vale como acerto (estoura balão).
func get_stuck() -> bool:
	if path == null:
		return spin_out(1.0)
	if _blocks_attack():
		return false
	sticky_timer = 1.5
	invuln_timer = 2.2
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	speed *= 0.4
	notice.emit("GRUDOU NA GOSMA!", Color(0.6, 1.0, 0.4))
	return true


# ===================================================================== poder do piloto

func power_ready() -> bool:
	return power_shots > 0


## O medidor enche sozinho; drift e vácuo aceleram, e quem está atrás enche um pouco mais rápido.
func _update_power(delta: float) -> void:
	if controls_locked or finished or power_shots > 0 or power_mode != "" or spin_timer > 0.0:
		return
	var total: int = maxi(get_tree().get_nodes_in_group("karts").size() - 1, 1)
	var rate: float = 1.0 + 0.3 * float(place - 1) / float(total)
	if drifting:
		rate *= 2.0
	elif draft_time > 0.25:
		rate *= 1.8
	_charge(delta * rate / POWER_FILL)


func _charge(amount: float) -> void:
	if power_shots > 0 or not PowerDefs.DATA.has(power_id):
		return
	power_charge = minf(power_charge + amount, 1.0)
	if power_charge >= 1.0:
		power_shots = PowerDefs.shots(power_id)
		power_filled.emit()


func use_power() -> void:
	if not power_ready() or controls_locked or finished or eliminated or power_mode != "":
		return
	if spin_timer > 0.0 or lift_timer > 0.0 or _fall_t > 0.0:
		return
	var target: KartController = PilotPower.find_target(self)
	if target == null and PowerDefs.needs_target(power_id):
		notice.emit("NINGUÉM POR PERTO NA FRENTE!", Color(1.0, 0.9, 0.6)) # não gasta
		return
	var loot: int = 0
	if power_id == "runa" and target != null and target.shield_timer <= 0.0:
		loot = target.held_item
	power_shots -= 1
	if power_shots <= 0:
		power_charge = 0.0
	if NetworkManager.active and is_multiplayer_authority():
		_item_counter += 1
		var gm: Node = get_tree().current_scene
		if gm != null and gm.has_method("send_net"):
			gm.call("send_net", "power", net_slot, [net_slot * 1000 + _item_counter, target.net_slot if target != null else -1, loot])
	PilotPower.spawn(self, target, loot)


## Gasta o escudo se houver um (poderes que não usam os outros efeitos).
func block_attack() -> bool:
	return _blocks_attack()


## Rugido do T-Rex: freia e derruba o item.
func scare(duration: float) -> bool:
	if _blocks_attack():
		return false
	var had: bool = held_item != ItemDefs.Type.NONE or item_rolling
	lose_item()
	scare_timer = duration
	invuln_timer = duration + 0.8
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	boost_power = 0.0
	speed *= 0.55
	notice.emit("QUE SUSTO! O ITEM CAIU!" if had else "QUE SUSTO!", PowerDefs.color("rexton"))
	return true


func lose_item() -> void:
	item_rolling = false
	held_item = spare_item
	spare_item = ItemDefs.Type.NONE
	item_changed.emit(held_item)


## Recebe um item; se já houver um na mão, ele fica guardado para depois.
func give_item(type: int) -> void:
	item_rolling = false
	if held_item != ItemDefs.Type.NONE:
		spare_item = held_item
	held_item = type
	item_changed.emit(type)


## Pista de Gelo. Na batalha vale como acerto.
func slip(duration: float) -> bool:
	if path == null:
		return spin_out(1.0)
	if _blocks_attack():
		return false
	slip_timer = duration
	_slip_dir = 1.0 if randf() > 0.5 else -1.0
	if absf(lateral) > 3.0:
		_slip_dir = -signf(lateral) # escorrega para o meio, não para o muro
	invuln_timer = duration + 1.0
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	speed *= 0.8
	notice.emit("ESCORREGOU NO GELO!", Color(0.7, 0.95, 1.0))
	if is_player:
		AudioManager.play_sfx("spin", -4.0, 1.3)
	return true


## Abdução: sobe no raio e fica preso até `drop()` (ou o tempo acabar).
func lift(duration: float) -> bool:
	if _blocks_attack():
		return false
	lift_timer = duration
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	boost_power = 0.0
	return true


func drop() -> void:
	lift_timer = 0.0
	if path == null:
		spin_out(1.0)
		return
	speed = stats.max_speed * 0.4
	invuln_timer = 1.6


## Abraço de Mamute: puxado para trás.
func yank() -> bool:
	if path == null:
		return spin_out(1.0)
	if _blocks_attack():
		return false
	speed *= 0.3
	_push = global_transform.basis.z * 12.0
	invuln_timer = 1.8
	drifting = false
	drift_level = 0
	boost_timer = 0.0
	boost_power = 0.0
	notice.emit("A TROMBA PEGOU VOCÊ!", PowerDefs.color("mamu"))
	bumped.emit()
	return true


## Mini-Portal: reaparece mais à frente, já andando no sentido da pista.
func warp_ahead(meters: float) -> void:
	if path == null:
		return
	var d: float = path_dist + meters
	for extra: float in [0.0, 5.0, -5.0, 10.0, -10.0, 15.0, 20.0]:
		if path.is_landing(path_dist + meters + extra):
			d = path_dist + meters + extra
			break
	path_dist = fposmod(d, path.length)
	var keep: float = maxf(speed, stats.max_speed * 0.8)
	reset_to_track()
	speed = keep
	velocity = -global_transform.basis.z * keep
	invuln_timer = maxf(invuln_timer, 1.0)
	_hole_free = 1.5
	apply_boost(6.0, 0.8)


## Manobra: tocar em DRIFT durante o pulo da rampa gira o kart e dá um turbo no pouso.
func do_trick() -> void:
	if not airborne or _tricked or spin_timer > 0.0:
		return
	_tricked = true
	trick_timer = TRICK_TIME
	if is_player:
		AudioManager.play_sfx("throw", 0.0, 1.5)


func _update_trick(delta: float) -> void:
	trick_timer = maxf(trick_timer - delta, 0.0)
	if not airborne:
		_tricked = false
	elif in_drift and not _drift_held:
		do_trick()
	_drift_held = in_drift


## Vácuo: colado atrás de alguém, na mesma linha, junta embalo e ganha um impulso para ultrapassar.
func _update_draft(delta: float) -> void:
	_draft_cd -= delta
	var near: bool = false
	if path != null and _draft_cd <= 0.0 and speed > stats.max_speed * 0.7 and spin_timer <= 0.0 and boost_timer <= 0.0 and not finished:
		for node in get_tree().get_nodes_in_group("karts"):
			var other: KartController = node as KartController
			if other == null or other == self or other.finished or absf(other.speed) < stats.max_speed * 0.6:
				continue
			var gap: float = path.signed_delta(path_dist, other.path_dist)
			if gap > 2.0 and gap < DRAFT_REACH and absf(other.lateral - lateral) < 1.8:
				near = true
				break
	draft_time = draft_time + delta if near else maxf(draft_time - delta * 2.0, 0.0)
	if draft_time >= DRAFT_NEED:
		draft_time = 0.0
		_draft_cd = 3.0
		apply_boost(7.0, 1.2)
		notice.emit("VÁCUO!", Color(0.8, 0.95, 1.0))


func reset_to_track() -> void:
	if path == null:
		return
	var tangent: Vector3 = path.tangent_at(path_dist)
	var lift: float = maxf(path.surface_y(path_dist + 1.2), path.surface_y(path_dist - 1.2))
	var p: Vector3 = path.point_at(path_dist) + path.right_at(path_dist) * path.safe_lane(path_dist) + Vector3(0.0, 0.3 + lift, 0.0)
	global_transform = Transform3D(Basis.looking_at(tangent, Vector3.UP), p)
	velocity = Vector3.ZERO
	_push = Vector3.ZERO
	airborne = false
	speed = 0.0
	drifting = false
	drift_level = 0
	spin_timer = 0.0
	frozen = false
	sticky_timer = 0.0
	slip_timer = 0.0
	lift_timer = 0.0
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
	if invuln_timer > 0.0:
		bits += 64
	for flag: Array in [[shield_timer > 0.0, 128], [slow_timer > 0.0, 256], [frozen, 512], [trick_timer > 0.0, 1024], [sticky_timer > 0.0, 2048], [lift_timer > 0.0, 4096]]:
		if flag[0]:
			bits += int(flag[1])
	bits += held_item * 8192 # os outros precisam saber para o Truque da Vovó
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
	drift_level = (bits >> 4) & 3
	invuln_timer = 0.3 if bits & 64 != 0 else 0.0
	shield_timer = 0.3 if bits & 128 != 0 else 0.0
	slow_timer = 0.3 if bits & 256 != 0 else 0.0
	frozen = bits & 512 != 0
	if bits & 1024 != 0 and trick_timer <= 0.0:
		trick_timer = TRICK_TIME
	sticky_timer = 0.3 if bits & 2048 != 0 else 0.0
	lift_timer = 0.3 if bits & 4096 != 0 else 0.0
	held_item = clampi(bits >> 13, 0, ItemDefs.COUNT)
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
	trick_timer = maxf(trick_timer - delta, 0.0)
	var t: float = clampf(delta * 12.0, 0.0, 1.0)
	global_position = global_position.lerp(_net_pos, t)
	rotation.y = lerp_angle(rotation.y, _net_rot, t)
	speed = _net_speed
	_update_track_position()
	_update_mood(delta)
	_update_look(delta)
	if visuals != null:
		visuals.update_visuals(delta, speed, _net_steer, drifting, drift_dir, drift_level,
			boost_timer > 0.0, spin_timer > 0.0 and not frozen, offroad, stats.max_speed)


# ===================================================================== humor do piloto (animações)

## Comemora depois da chegada e dá uma olhada para trás quando um rival encosta.
func _update_mood(delta: float) -> void:
	if visuals == null:
		return
	visuals.celebrating = finished or trick_timer > 0.0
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
