class_name KartAI
extends Node
## Piloto automático: segue a pista em faixa própria, faz drift nas curvas, procura caixas de item e
## faixas de turbo, desvia de karts e armadilhas e usa cada item na hora certa.
## A dificuldade (Global.ai_level) muda a esperteza e o tempo de reação.

var kart: KartController
var lane_offset: float = 0.0
var battle_mode: bool = false
var _smart: float = 0.7          # 0..1
var _avoid: float = 0.0
var _wobble: float = 0.0
var _react: float = 1.0          # demora antes de pensar em usar o item
var _item_timer: float = 0.0
var _power_timer: float = 0.0
var _stuck_timer: float = 0.0
var _best_t: float = 0.0        # tempo desde o último avanço de verdade na pista
var _best_dist: float = 0.0
var _time: float = 0.0
var _drifting: bool = false      # quer manter o drift
var _drift_dir: float = 0.0
var _drift_t: float = 0.0
var _drift_cd: float = 0.0
var _hazard_near: bool = false
var _wait: bool = false          # perigo fechando a pista inteira logo à frente


func _ready() -> void:
	kart = get_parent() as KartController
	_smart = [0.3, 0.7, 1.0][Global.ai_level()]
	lane_offset = randf_range(-4.5, 4.5)
	_wobble = randf() * 10.0
	_react = _new_reaction()
	kart.jumped.connect(func() -> void:
		if randf() < _smart * 0.55:
			kart.do_trick())
	# alguns bots também acertam a largada
	if randf() < _smart * 0.5:
		kart.start_hold = randf_range(0.5, 1.5)


func _new_reaction() -> float:
	return randf_range(0.5, 1.5) + (1.0 - _smart) * 2.5


func _physics_process(delta: float) -> void:
	if kart == null or kart.stats == null or kart.is_remote or not kart.is_multiplayer_authority():
		return
	if kart.eliminated:
		return
	_time += delta
	if battle_mode:
		_battle_step(delta)
		_handle_stuck(delta)
		_handle_items(delta)
		_handle_power(delta)
		return
	if kart.path == null:
		return
	_race_step(delta)
	_dodge(delta)
	_handle_stuck(delta)
	_handle_items(delta)
	_handle_power(delta)


# ===================================================================== corrida

func _race_step(delta: float) -> void:
	var path: TrackPath = kart.path
	var speed_abs: float = absf(kart.speed)
	var look: float = 12.0 + speed_abs * 0.55
	var max_lane: float = path.half_width - 2.5
	if _ramp_near(60.0): # mira o meio da rampa, sem cortar a curva por fora do asfalto
		max_lane = minf(max_lane, 3.0)
		look *= 0.7
	var to_slide: float = path.signed_delta(kart.path_dist, path.slide) if path.slide >= 0.0 else -1.0
	var lining_up: bool = to_slide > 0.0 and to_slide < 55.0
	if lining_up: # alinha com o meio antes de entrar no tobogã
		max_lane = minf(max_lane, 3.0)
		look *= 0.75
	var target_d: float = kart.path_dist + look
	var wanted: float = _drift_dir * 3.0 if _drifting else _wanted_lane() # no drift, por dentro da curva
	if path.on_slide(kart.path_dist, 45.0): # entra no tobogã longe das bordas
		max_lane = minf(max_lane, 5.0)
	var lane: float = _around_obstacles(clampf(wanted + _avoid, -max_lane, max_lane), look, path.half_width - 1.4)
	if path.on_slide(kart.path_dist, 3.0) and absf(kart.lateral) > path.half_width + 0.4:
		lane = signf(kart.lateral) * (path.half_width + path.wall_limit) * 0.5 # errou a entrada: vai pelo corredor do lado
	if not path.hazards.is_empty():
		lane = _hazard_lane(lane)
		if _hazard_near:
			target_d = kart.path_dist + minf(look, 10.0 + speed_abs * 0.25)
	var target: Vector3 = path.point_at(target_d) + path.right_at(target_d) * lane
	var ang: float = kart.angle_to(target)

	var curve: float = path.turn_angle(kart.path_dist + 8.0, 28.0)
	_drift_step(delta, ang)
	if _drifting:
		# no drift o kart desliza para fora: mira usando a direção em que ele realmente anda
		if kart.drifting:
			ang += _drift_dir * 0.45
			kart.in_steer = clampf(ang * 2.0, -1.0, 1.0)
		else:
			kart.in_steer = _drift_dir * maxf(absf(ang * 1.8), 0.5)
		kart.in_throttle = 1.0
		kart.in_brake = 0.0
	else:
		kart.in_steer = clampf(ang * 1.8, -1.0, 1.0)
		if curve > 0.45 and speed_abs > kart.stats.max_speed * (0.95 - curve * 0.6):
			kart.in_throttle = 0.0
			kart.in_brake = clampf((curve - 0.35) * 1.2, 0.2, 0.7)
		else:
			kart.in_throttle = 1.0
			kart.in_brake = 0.0
	if lining_up and not kart.drifting and absf(kart.lateral) > path.half_width - 1.5 and speed_abs > kart.stats.max_speed * 0.6:
		kart.in_throttle = 0.0 # muito aberto: alivia para não errar a entrada
	if _wait and not kart.finished and speed_abs > 7.0: # todas as faixas fechadas: espera passar
		kart.in_throttle = 0.0
		kart.in_brake = 1.0
	if kart.finished:
		kart.in_throttle = 0.7
	kart.in_drift = _drifting


## Faixa desejada: a própria, ou a da próxima caixa de item / faixa de turbo.
func _wanted_lane() -> float:
	var path: TrackPath = kart.path
	var own: float = lane_offset + sin(_time * 0.45 + _wobble) * 1.8
	if _smart < 0.5:
		return own
	for p in path.pads:
		var gap: float = path.signed_delta(kart.path_dist, float(p["d"]))
		if gap > 0.0 and gap < 55.0:
			return float(p["lat"])
	if kart.held_item == ItemDefs.Type.NONE and not kart.item_rolling:
		for b in path.box_dists:
			var gap2: float = path.signed_delta(kart.path_dist, b)
			if gap2 > 0.0 and gap2 < 50.0:
				return clampf(roundf(own / 5.0), -1.0, 1.0) * 5.0
	return own


## Pedra, tora ou pneus à frente: passa pelo lado livre mais perto.
func _around_obstacles(lane: float, look: float, limit: float) -> float:
	var path: TrackPath = kart.path
	for o in path.obstacles:
		var gap: float = path.signed_delta(kart.path_dist, float(o["d"]))
		if gap < -1.5 or gap > look + 16.0:
			continue
		var lat: float = o["lat"]
		var need: float = float(o["r"]) + 2.3
		if absf(lane - lat) >= need:
			continue
		var right: float = lat + need
		var left: float = lat - need
		if right > limit:
			return left
		if left < -limit:
			return right
		return right if kart.lateral >= lat else left
	return lane


## Pistas secretas: escolhe a faixa que estará livre quando o kart chegar lá.
## De vez em quando o bot "não vê" um perigo e se dá mal, como uma pessoa.
func _hazard_lane(lane: float) -> float:
	_wait = false
	_hazard_near = false
	var path: TrackPath = kart.path
	var v: float = maxf(kart.speed, 12.0)
	var near: Array[Dictionary] = []
	var first: float = INF
	for h: Dictionary in path.hazards:
		var gap: float = path.signed_delta(kart.path_dist, float(h["d"]))
		if gap < -float(h["len"]) or gap > v * 1.5 + 8.0 or str(h["ef"]) == "pulo":
			continue
		if fposmod(float(h["d"]) * 7.31 + float(kart.net_slot) * 3.7, 1.0) > 0.55 + _smart * 0.42:
			continue
		near.append(h)
		first = minf(first, gap)
	if near.is_empty():
		return lane
	_drifting = false
	_hazard_near = true
	var closest: float = INF # quanto a fileira mais próxima atrapalha na melhor faixa
	var best: float = lane
	var best_cost: float = INF
	for c: float in [lane, -7.4, -5.0, -2.5, 0.0, 2.5, 5.0, 7.4]:
		var cost: float = absf(c - lane) * 0.15 + absf(c - kart.lateral) * 0.12
		var row: float = 0.0
		for h in near:
			var after: float = path.signed_delta(kart.path_dist, float(h["d"])) - first
			if after > 10.0: # uma fileira de cada vez (e um olho na seguinte)
				continue
			var gap: float = maxf(path.signed_delta(kart.path_dist, float(h["d"])), 0.0)
			var span: float = float(h["len"])
			for k in 3:
				var at: float = float(h["d"]) + span * 0.5 * float(k)
				var t: float = path.clock + (gap + span * 0.5 * float(k)) / v + 0.12 * float(k - 1)
				if path.hazard_hits(h, t, at, c, 1.1):
					cost += (30.0 if after < 1.0 else 12.0) / (1.0 + gap * 0.06)
					if after < 1.0:
						row = 1.0
					break
		closest = minf(closest, row)
		if cost < best_cost:
			best_cost = cost
			best = c
	_wait = closest > 0.5 and first > 1.0 and first < v * 0.8 + 5.0
	return best


func _ramp_near(distance: float) -> bool:
	for r in kart.path.ramps:
		var gap: float = kart.path.signed_delta(kart.path_dist, r)
		if gap > -TrackPath.RAMP_LENGTH and gap < distance:
			return true
	return false


func _drift_step(delta: float, ang: float) -> void:
	_drift_cd -= delta
	var path: TrackPath = kart.path
	var room: bool = absf(kart.lateral) < path.half_width - 1.0
	room = room and not path.on_slide(kart.path_dist, 30.0) and not path.obstacle_near(kart.path_dist, 34.0)
	room = room and not _ramp_near(42.0) # chega na rampa sem estar de lado
	if not _drifting:
		if _drift_cd > 0.0 or kart.finished or kart.controls_locked or kart.airborne or not room:
			return
		var bend: float = path.turn_signed(kart.path_dist + 4.0, 36.0)
		if absf(bend) > 0.5 and signf(ang) == signf(bend) and absf(ang) > 0.12 and kart.lateral * signf(bend) > -path.half_width * 0.4 and kart.speed > kart.stats.max_speed * 0.6:
			if randf() > _smart: # nem todo bot faz drift em toda curva
				_drift_cd = 2.0
				return
			_drifting = true
			_drift_dir = signf(bend)
			_drift_t = 0.0
		return
	_drift_t += delta
	var left: float = path.turn_signed(kart.path_dist + 2.0, 22.0) * _drift_dir
	var lost: bool = _drift_t > 0.3 and not kart.drifting
	var wide: bool = kart.lateral * _drift_dir < -(path.half_width - 3.0) # abrindo demais
	if left < 0.2 or wide or _drift_t > 3.2 or not room or lost or kart.spin_timer > 0.0:
		_drifting = false
		_drift_cd = 0.8


## Desvia de karts à frente e de armadilhas no chão.
func _dodge(delta: float) -> void:
	var push: float = 0.0
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == kart:
			continue
		var ahead: float = kart.path.signed_delta(kart.path_dist, other.path_dist)
		if ahead > 0.0 and ahead < 14.0 and absf(other.lateral - kart.lateral) < 2.6:
			var side: float = signf(kart.lateral - other.lateral)
			if side == 0.0:
				side = 1.0 if randf() > 0.5 else -1.0
			push += side * 3.5
	if _smart > 0.5:
		var b: Basis = kart.global_transform.basis
		for node in get_tree().get_nodes_in_group("net_items"):
			if not (node is ItemHazard):
				continue
			var rel: Vector3 = (node as Node3D).global_position - kart.global_position
			var front: float = rel.dot(-b.z)
			var across: float = rel.dot(b.x)
			if front > 0.0 and front < 26.0 and absf(across) < 2.4:
				push += -5.0 if across > 0.0 else 5.0
	_avoid = lerpf(_avoid, clampf(push, -5.0, 5.0), clampf(delta * 4.0, 0.0, 1.0))


# ===================================================================== batalha

## Persegue o rival mais próximo, evita o chafariz central e as paredes.
func _battle_step(_delta: float) -> void:
	var pos: Vector3 = kart.global_position
	pos.y = 0.0
	var target: KartController = _nearest_rival()
	var aim: Vector3 = -pos
	if target != null and pos.length() < 62.0:
		aim = target.global_position - pos
	if pos.length() < 15.0:
		aim = pos # perto do chafariz: afasta
	var ang: float = kart.angle_to(kart.global_position + aim)
	kart.in_steer = clampf(ang * 1.8, -1.0, 1.0)
	# meia-volta: alivia para virar mais fechado e não ir para a parede
	kart.in_throttle = 0.0 if absf(ang) > 1.0 and absf(kart.speed) > kart.stats.max_speed * 0.45 else 1.0
	kart.in_brake = 0.0
	kart.in_drift = false
	# obstáculo logo à frente: vira para o lado livre
	var from: Vector3 = kart.global_position + Vector3.UP * 0.6
	var b: Basis = kart.global_transform.basis
	var reach: float = 5.0 + absf(kart.speed) * 0.4
	for side: float in [-0.9, 0.9]:
		var start: Vector3 = from + b.x * side
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start - b.z * reach, 2)
		var hit: Dictionary = kart.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var out: float = b.x.dot(hit["normal"] as Vector3)
		if absf(out) < 0.15:
			out = -side # de frente: foge para o lado oposto ao que encostou primeiro
		kart.in_steer = signf(out)
		if absf(kart.speed) > kart.stats.max_speed * 0.5:
			kart.in_throttle = 0.0
		break


func _nearest_rival() -> KartController:
	var best: KartController = null
	var best_d: float = INF
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == kart or other.eliminated:
			continue
		var d: float = kart.global_position.distance_to(other.global_position)
		if d < best_d:
			best_d = d
			best = other
	return best


# ===================================================================== comum

func _handle_stuck(delta: float) -> void:
	if kart.controls_locked or kart.finished:
		_stuck_timer = 0.0
		_best_t = 0.0
		return
	if kart.path != null and not battle_mode: # indo e voltando no mesmo lugar também é estar preso
		_best_t += delta
		if absf(kart.path.signed_delta(_best_dist, kart.path_dist)) > 8.0:
			_best_dist = kart.path_dist
			_best_t = 0.0
		elif _best_t > 5.0:
			if NetworkManager.is_headless():
				print("SIM   PRESO %s dist=%.1f lat=%.1f y=%.2f vel=%.1f dir=%.2f" % [kart.name, kart.path_dist, kart.lateral,
					kart.global_position.y, kart.speed, kart.path.tangent_at(kart.path_dist).dot(-kart.global_basis.z)])
			kart.reset_to_track()
			_best_t = 0.0
			_stuck_timer = 0.0
			return
	if absf(kart.speed) < 1.5 and kart.spin_timer <= 0.0:
		_stuck_timer += delta
		if _stuck_timer > 2.5:
			kart.reset_to_track()
			_stuck_timer = 0.0
	else:
		_stuck_timer = 0.0


func _handle_items(delta: float) -> void:
	if kart.held_item == ItemDefs.Type.NONE or kart.controls_locked or kart.finished:
		_item_timer = 0.0
		return
	_item_timer += delta
	if _item_timer < _react:
		return
	# sem chance boa por muito tempo: usa assim mesmo para poder pegar outro
	if _good_moment() or _item_timer > 11.0:
		_item_timer = 0.0
		_react = _new_reaction()
		kart.use_item()


func _handle_power(delta: float) -> void:
	if not kart.power_ready() or kart.controls_locked or kart.finished:
		_power_timer = 0.0
		return
	_power_timer += delta
	if _power_timer < 0.6 + _react * 0.7:
		return
	if _power_moment() or _power_timer > 14.0:
		_power_timer = 0.0
		kart.use_power()


func _power_moment() -> bool:
	var id: String = kart.power_id
	if id in ["rexton", "runa", "zuzu", "mamu"]:
		return PilotPower.find_target(kart) != null
	if battle_mode:
		var rival: KartController = _nearest_rival()
		return rival != null and kart.global_position.distance_to(rival.global_position) < 22.0
	var path: TrackPath = kart.path
	var straight: float = path.turn_angle(kart.path_dist + 4.0, 55.0)
	var calm: bool = kart.boost_timer <= 0.0 and not _drifting and kart.is_on_floor()
	match id:
		"brunhild":
			return straight < 0.5 and _someone(3.0, 24.0)
		"ugo":
			return calm
		"farao", "olaf":
			return kart.is_on_floor() and _someone(-20.0, -4.0)
		"trixie":
			return calm and not path.on_slide(kart.path_dist, 70.0) and not _ramp_near(60.0) and straight < 0.5
		"cometa":
			return calm and path.turn_angle(kart.path_dist + 4.0, 80.0) < 0.35 and not path.obstacle_near(kart.path_dist, 40.0)
		"kenzo", "faisca":
			return calm and straight < 0.4
	return true


func _someone(from: float, to: float) -> bool:
	for other in PilotPower.rivals(kart):
		var gap: float = PilotPower.ahead(kart, other)
		if gap > from and gap < to:
			return true
	return false


func _good_moment() -> bool:
	var item: int = kart.held_item
	var throws: bool = ItemDefs.is_thrown(item)
	if battle_mode:
		var rival: KartController = _nearest_rival()
		var far: float = kart.global_position.distance_to(rival.global_position) if rival != null else 999.0
		return far < (11.0 if item == ItemDefs.Type.MARTELO else 55.0) or not (throws or item == ItemDefs.Type.MARTELO)
	if _smart < 0.5:
		return true # fácil: usa sem pensar
	if item == ItemDefs.Type.ESCUDO or item == ItemDefs.Type.PORTAL:
		return kart.is_on_floor()
	if item == ItemDefs.Type.RELOGIO:
		return kart.place > 1
	if item == ItemDefs.Type.FOGUETE:
		return kart.boost_timer <= 0.0 and not _drifting and kart.path.turn_angle(kart.path_dist + 4.0, 45.0) < 0.4
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other == null or other == kart or other.finished:
			continue
		var gap: float = kart.path.signed_delta(kart.path_dist, other.path_dist)
		if item == ItemDefs.Type.MARTELO:
			if absf(gap) < 11.0 and other.invuln_timer <= 0.0:
				return true
			continue
		if item == ItemDefs.Type.NEVE and absf(other.lateral - kart.lateral) > 3.5:
			continue
		if throws and gap > 5.0 and gap < 60.0 and other.invuln_timer <= 0.0:
			return true
		if not throws and gap < -4.0 and gap > -24.0 and absf(other.lateral - kart.lateral) < 4.0:
			return true # alguém colado atrás, na mesma faixa
	return false
