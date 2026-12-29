extends Node
## Também: secreta=castelo (uma pista secreta) e copa=1 (uma etapa inteira: corrida, portal, torcida, pontos).
## Corrida simulada só com bots, 4x mais rápida: confere física e IA sem ninguém olhar. Uso:
##   godot --headless --path . -- --simbot pista=0      (número no catálogo; depois da última = Batalha de Balões)

const SPEED: int = 4
var _index: int = 0
var _secret: String = ""
var _cup: bool = false
var _finished: int = 0
var _crooked: bool = false # torto=1: joga um kart torto na rampa, a toda, para os dois lados
var _throws: int = 0
var _next: float = 0.0
var _game: GameManager
var _t: float = 0.0
var _stats: Dictionary = {}
var _done: bool = false
var _bad_nose: int = 0 # vezes em que ficou encalhado na ponta da mureta
var _items: bool = false # itens=1: todos os karts usam todos os itens, sem parar
var _used: Dictionary = {}
var _powers: bool = false # poder=1: os 12 poderes em rodízio, medindo quanto cada um rende
var _power_used: Dictionary = {}
var _samples: Array[Dictionary] = []
var _gain: Dictionary = {}
var _turn: int = 0
var _hurt: int = 0
var _hits: int = 0
var _tricks: int = 0
var _drafts: int = 0
var _attacked: bool = false # torto: o kart lançado levou um item
var _missing: bool = false # faltou algum elemento na pista


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("pista="):
			_index = int(a.trim_prefix("pista="))
		if a.begins_with("secreta="):
			_secret = a.trim_prefix("secreta=")
		_cup = _cup or a == "copa=1"
		_items = _items or a == "itens=1"
		_crooked = _crooked or a == "torto=1"
		_powers = _powers or a == "poder=1"
	Engine.time_scale = float(SPEED)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 64
	process_physics_priority = 100
	await get_tree().create_timer(1.0).timeout
	if _secret != "":
		Global.set_secret(_secret, Global.sample_results(2))
		Global.fill_bets()
		Global.goto_secret_race()
	elif _cup:
		Global.start_cup([0, 1])
		Global.laps = 1
	elif _index >= TrackCatalog.count():
		Global.start_battle()
	else:
		Global.start_quick(_index, 2)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if get_tree().current_scene is Podium:
		_finish("")
		return
	if _t > 260.0:
		_finish("TEMPO ESGOTADO")
		return
	var g: GameManager = get_tree().current_scene as GameManager
	if g == null or not g.loaded:
		return
	if g != _game:
		_game = g
		_setup(g)
	if _items and not g.karts[0].controls_locked:
		_shower(g)
	if _powers and not g.karts[0].controls_locked:
		_power_round(g)
	if _crooked and not g.player.controls_locked:
		_throw_crooked(g.player)
	for k in g.karts:
		var s: Dictionary = _stats[k.name]
		if k.controls_locked or k.finished or k.eliminated:
			continue
		s["n"] += 1
		if k.offroad:
			s["fora"] += 1
		if k.path != null and k.path.wall_limit > 0.0:
			s["alem"] = maxf(s["alem"], snappedf(absf(k.lateral) - k.path.wall_limit, 0.01))
		if g.is_battle: # quem voa pode pousar numa construção, mas tem de sair logo
			s["preso"] = int(s["preso"]) + 1 if k.global_position.y > 1.0 and k.lift_timer <= 0.0 and k.power_mode == "" else 0
			s["alto"] = maxi(s["alto"], s["preso"])
		if k.global_position.y > s["alt"] and (not g.is_battle or k.is_on_floor()): # na batalha o Ovo e a Abdução voam
			s["alt"] = snappedf(k.global_position.y, 0.01)
			s["onde"] = Vector3i(k.global_position)
		if k.global_position.y < -1.0:
			s["caiu"] += 1


## Chuva de itens: a cada 1,2 s cada kart usa o próximo tipo.
func _shower(g: GameManager) -> void:
	if _t < _next:
		return
	_next = _t + 1.2
	_throws += 1
	for i in g.karts.size():
		var k: KartController = g.karts[i]
		if k.finished or k.eliminated or k.spin_timer > 0.0:
			continue
		k.item_rolling = false
		k.held_item = (_throws + i) % ItemDefs.COUNT + 1
		k.use_item()


## A cada 1,5 s um kart (em rodízio) usa o próximo poder. Mede quantos metros ele ganhou dos outros em 7 s.
func _power_round(g: GameManager) -> void:
	for k in g.karts:
		k.power_charge = 0.0
	for s: Dictionary in _samples.duplicate():
		if _t >= float(s["t"]):
			_samples.erase(s)
			var k: KartController = s["k"]
			if not k.finished:
				var id: String = s["id"]
				if not _gain.has(id):
					_gain[id] = []
				(_gain[id] as Array).append(_lead(g, k) - float(s["lead"]))
	if _t < _next:
		return
	var user: KartController = g.karts[_turn % g.karts.size()]
	if user.finished or user.eliminated:
		_turn += 1
		return
	if user.spin_timer > 0.0 or user.lift_timer > 0.0 or user.power_mode != "":
		return
	_next = _t + 1.5
	user.power_id = str(PowerDefs.DATA.keys()[(_turn * 5 + _turn / 12) % 12])
	_turn += 1
	user.power_shots = 1
	user.use_power()
	if user.power_shots == 0:
		_samples.append({"k": user, "id": user.power_id, "t": _t + 7.0, "lead": _lead(g, user)})
	user.power_shots = 0


## Metros na frente da média dos outros.
func _lead(g: GameManager, k: KartController) -> float:
	if g.is_battle or k.race_progress <= 0.0:
		return 0.0
	var sum: float = 0.0
	for other in g.karts:
		if other != k:
			sum += other.race_progress
	return (k.race_progress - sum / float(g.karts.size() - 1)) * g.track.path.length


## A cada 3 s: kart no pé da rampa, virado para o muro e com turbo.
func _throw_crooked(k: KartController) -> void:
	for other in _game.karts: # este teste é só da pista
		other.power_charge = 0.0
	k.in_throttle = 1.0
	k.in_steer = 0.0
	if _t < _next:
		return
	var goal: float = k.path.slide if _throws <= 28 else float(k.path.obstacles[(_throws - 29) % 3]["d"])
	var short: bool = _throws > 24 and k.path.signed_delta(goal, k.path_dist) < 6.0
	if short and _attacked: # levou item de um rival no caminho: não vale, joga de novo igual
		print("SIM   atingido no lançamento %d (dist=%.1f vel=%.1f), repete" % [_throws, k.path_dist, k.speed])
		_throws -= 1
	elif short:
		_bad_nose += 1
		print("SIM   ENCALHOU: dist=%.1f lat=%.1f vel=%.1f" % [k.path_dist, k.lateral, k.speed])
	if _throws >= 34:
		_finish("")
		return
	_next = _t + 3.0
	var side: float = 1.0 if _throws % 2 == 0 else -1.0
	var angle: float = [0.15, 0.3, 0.45, 0.6][(_throws / 2) % 4]
	var d: float = k.path.ramps[0] - 1.0
	if _throws >= 16: # tobogã: na entrada e no topo, também torto
		d = k.path.slide + (-1.0 if _throws < 20 else TrackPath.SLIDE_UP + 2.0)
	var lane: float = side * (2.0 if _throws < 8 else -3.0)
	if _throws >= 24: # de quina na ponta da mureta do tobogã
		d = k.path.slide - 14.0
		angle = 0.0
		lane = side * (k.path.half_width + [0.2, 0.7][(_throws / 2) % 2])
		if _throws >= 28:
			var o: Dictionary = k.path.obstacles[(_throws - 28) % 3]
			d = float(o["d"]) - 14.0
			lane = float(o["lat"]) + side * [0.3, 0.05, 0.8][(_throws - 28) / 2]
	var dir: Vector3 = k.path.tangent_at(d).rotated(Vector3.UP, -side * angle)
	k.global_position = k.path.point_at(d) + k.path.right_at(d) * lane + Vector3.UP * (0.1 + k.path.surface_y(d))
	k.look_at(k.global_position + dir, Vector3.UP)
	k.speed = k.stats.max_speed + 8.0
	k.velocity = dir * k.speed
	k.spin_timer = 0.0
	k.airborne = false
	k.apply_boost(10.0, 1.5)
	k.refresh_path_position()
	_attacked = false
	_throws += 1


func _setup(g: GameManager) -> void:
	if _cup:
		_t = 0.0
		print("SIM copa: ", "corrida secreta em %s, jogador %s" % [g.secret_id, "correndo" if g.player != null else "assistindo"] if g.secret_id != "" else "corrida normal")
	if _cup or _secret != "":
		g.lap_manager.kart_finished.connect(func(k: KartController, place: int, t: float) -> void:
			_finished = place
			print("SIM   chegou %dº slot %d em %.1f s" % [place, k.net_slot, t]))
	if g.player != null and not _crooked:
		g.player.is_player = false # o kart do jogador também vira bot
		var ai := KartAI.new()
		ai.name = "KartAI"
		ai.battle_mode = g.is_battle
		g.player.add_child(ai)
	elif g.player != null:
		g.player.is_player = false
	_stats.clear()
	for k in g.karts:
		var s: Dictionary = {"n": 0, "fora": 0, "alt": 0.0, "onde": Vector3i.ZERO, "alem": -99.0, "caiu": 0, "drift": 0, "parede": 0, "giro": 0, "pulo": 0, "turbo": 0, "batida": 0, "preso": 0, "alto": 0, "voltas": []}
		_stats[k.name] = s
		k.drift_boost_released.connect(func(_l: int) -> void: s["drift"] += 1)
		k.hit_wall.connect(func(_i: float) -> void: s["parede"] += 1)
		k.spun_out.connect(func() -> void: s["giro"] += 1)
		k.jumped.connect(func() -> void: s["pulo"] += 1)
		k.boosted.connect(func(_p: float) -> void: s["turbo"] += 1)
		k.bumped.connect(func() -> void: s["batida"] += 1)
		if k.is_player:
			k.spun_out.connect(func() -> void: _attacked = true)
			k.attacked.connect(func() -> void: _attacked = true)
			k.notice.connect(func(text: String, _c: Color) -> void:
				_attacked = _attacked or text in ["TEMPO LENTO!", "GRUDOU NA GOSMA!"])
		k.item_used.connect(func(type: int) -> void: _used[type] = int(_used.get(type, 0)) + 1)
		k.rival_hit.connect(func() -> void: _hits += 1)
		k.attacked.connect(func() -> void: _hurt += 1)
		k.power_used.connect(func(id: String) -> void: _power_used[id] = int(_power_used.get(id, 0)) + 1)
		k.notice.connect(func(text: String, _c: Color) -> void:
			_tricks += 1 if text == "MANOBRA!" else 0
			_drafts += 1 if text == "VÁCUO!" else 0)
	if g.lap_manager != null:
		var p: TrackPath = g.track.path
		_missing = p.slide < 0.0 or p.obstacles.size() < 3 or p.ramps.size() < 2
		if g.secret_id != "":
			print("SIM secreta=%s comprimento=%.1f (dados %.1f) perigos=%d" % [g.secret_id, p.length, float(SecretTracks.DATA[g.secret_id]["L"]), p.hazards.size()])
			g.lap_manager.race_finished.connect(func(_r: Array) -> void: print("SIM   progresso no fim: ", g.karts.map(func(k: KartController) -> String: return "%.2f" % k.race_progress)))
			return
		print("SIM pista=%d comprimento=%.0f rampa=%s turbos=%s" % [_index, g.track.path.length, g.track.path.ramps, g.track.path.pads])
		print("SIM   tobogã em %.0f, obstáculos: %s" % [g.track.path.slide, g.track.path.obstacles.map(func(o: Dictionary) -> String: return "%.0f/%.1f" % [o["d"], o["lat"]])])
		g.lap_manager.lap_completed.connect(func(k: KartController, _lap: int, t: float) -> void:
			_stats[k.name]["voltas"].append("%.1f" % t))


func _finish(problem: String) -> void:
	_done = true
	var tot: Dictionary = {"n": 0, "fora": 0, "caiu": 0, "drift": 0, "parede": 0, "giro": 0, "pulo": 0}
	var laps: int = 0
	for key in _stats:
		var s: Dictionary = _stats[key]
		print("SIM   %s %s" % [key, s])
		laps += (s["voltas"] as Array).size()
		for f in tot:
			tot[f] += s[f]
	var off: float = 100.0 * float(tot["fora"]) / maxf(float(tot["n"]), 1.0)
	print("SIM total pista=%d voltas=%d fora=%.1f%% %s" % [_index, laps, off, tot])
	print("SIM   itens usados %s, acertos %d, manobras %d, vácuos %d" % [_used, _hits, _tricks, _drafts])
	print("SIM   poderes %s, ataques que pegaram %d" % [_power_used, _hurt])
	if not _crooked and not _powers and not _items:
		print("SIM CHEGADA ", " ".join(PackedStringArray(Global.race_results.map(func(e: Dictionary) -> String: return (e["stats"] as RacerStats).id))))
	for id in _gain:
		var list: Array = _gain[id]
		var sum: float = 0.0
		for v: float in list:
			sum += v
		print("SIM GANHO %s %.1f m em %d usos" % [id, sum / float(list.size()), list.size()])
	var bad: PackedStringArray = []
	if _powers and _power_used.size() < 12:
		bad.append("faltou poder")
	if not _powers and not _crooked and _secret == "" and not _cup and _index < TrackCatalog.count() and _power_used.size() < 4:
		bad.append("bots quase não usam o poder")
	if _items and (_used.size() < ItemDefs.COUNT or _hits < 10):
		bad.append("faltou item ou acerto")
	if _secret != "" or _cup:
		_check_secret(bad, problem, off)
		return
	if problem != "":
		bad.append(problem)
	if _bad_nose > 0:
		bad.append("encalhou %d vezes (mureta do tobogã ou obstáculo)" % _bad_nose)
	for key in _stats:
		if _stats[key]["alem"] > 0.3:
			bad.append("%s passou do muro" % key)
	if tot["caiu"] > 0:
		bad.append("kart caiu do mapa")
	if _index >= TrackCatalog.count():
		for key in _stats:
			if _stats[key]["alto"] > 120: # 2 s
				bad.append("%s ficou preso em cima de um obstáculo" % key)
	if _crooked:
		if _stats[_game.player.name]["pulo"] < 6:
			bad.append("o kart torto quase não pulou")
	elif _index < TrackCatalog.count():
		if _missing:
			bad.append("faltou tobogã, rampa ou obstáculo")
		var climbed: int = 0
		for key in _stats:
			if _stats[key]["alt"] > TrackPath.SLIDE_HEIGHT - 0.5:
				climbed += 1
		if climbed < 6:
			bad.append("só %d karts subiram no tobogã" % climbed)
		if laps < 16:
			bad.append("nem todos completaram as voltas")
		if tot["pulo"] < 14:
			bad.append("poucos pulos na rampa")
		if tot["drift"] < 8:
			bad.append("bots quase não fazem drift")
		if off > 15.0:
			bad.append("bots saem demais da pista")
	print("SIM pista=%d%s %s" % [_index, " itens" if _items else (" poder" if _powers else ""), "PASSOU" if bad.is_empty() else "FALHOU: " + ", ".join(bad)])
	get_tree().quit(0 if bad.is_empty() else 1)


func _check_secret(bad: PackedStringArray, problem: String, off: float) -> void:
	if problem != "":
		bad.append(problem)
	if _finished < 1:
		bad.append("ninguém chegou")
	if off > 20.0:
		bad.append("bots saem demais da pista")
	for key in _stats:
		if _stats[key]["alem"] > 0.6:
			bad.append("%s passou do muro" % key)
	var res: Dictionary = Global.secret_result
	if res.is_empty() or (res["order"] as Array).size() != 3:
		bad.append("faltou o resultado da corrida secreta")
	elif _cup:
		var sum: int = 0
		for id in Global.cup_points:
			sum += int(Global.cup_points[id])
		var want: int = 58 + Global.SECRET_PRIZE + (res["points"] as Dictionary).size() - 1
		print("SIM copa: vencedor %s, pontos %s, soma %d (esperado %d)" % [res["winner"]["name"], res["points"], sum, want])
		if sum != want:
			bad.append("pontos errados")
		if Global.race_results.size() != 8:
			bad.append("resultado normal perdido")
	var label: String = "copa" if _cup else "secreta=" + _secret
	print("SIM %s %s" % [label, "PASSOU" if bad.is_empty() else "FALHOU: " + ", ".join(bad)])
	get_tree().quit(0 if bad.is_empty() else 1)
