class_name GameManager
extends Node3D
## Orquestra a corrida em todos os modos: Corrida/Copa/Desafio (voltas), Batalha de Balões e Online.
## Online: cada peer simula o próprio kart; o anfitrião simula os bots e decide o resultado.

const PLAYER_SCENE: PackedScene = preload("res://scenes/karts/PlayerKart.tscn")
const AI_SCENE: PackedScene = preload("res://scenes/karts/AIKart.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/HUD.tscn")
const PLAYER_GRID_SLOT: int = 5 # largada no fundo do grid: dá o desafio de remontar

var track: TrackBase
var karts: Array[KartController] = []
var player: KartController
var lap_manager: LapManager
var battle: BattleManager
var checkpoints: CheckpointSystem
var challenge_tracker: ChallengeTracker
var hud: Node

var is_battle: bool = false
var online: bool = false
var is_host: bool = true
var total_laps: int = 3
var _band_timer: float = 0.0
var _intro: RaceIntro
var _ready_peers: Dictionary = {}
var _started: bool = false
var _concluded: bool = false
var loaded: bool = false # pista e karts prontos
# ---- corrida secreta (Copa e Online)
var secret_id: String = ""   # esta corrida É a secreta
var next_secret: String = "" # pista secreta que se abre no fim desta corrida
var my_cheer: int = -1       # slot do finalista para quem este jogador torce
const PORTAL_WAIT: float = 11.5 # cena do portal
const CHEER_WAIT: float = 14.0  # sorteio + escolha da torcida (online)
const WAIT_ALL: float = 20.0 # servidor: espera no máximo isto todos carregarem


func _ready() -> void:
	Global.new_record = false
	Global.challenge_result = {}
	online = NetworkManager.active and Global.mode == Global.Mode.ONLINE
	NetworkManager.race = self if online else null
	is_host = (not online) or multiplayer.is_server()
	var cfg: Dictionary = NetworkManager.config if online else {}
	is_battle = Global.mode == Global.Mode.BATTLE or (online and bool(cfg.get("battle", false)))
	total_laps = int(cfg.get("laps", Global.laps)) if online else Global.laps
	if Global.secret_running:
		if online:
			_secret_from_config(cfg)
		else:
			for e: Dictionary in Global.secret["base"]:
				if bool(e["is_player"]):
					my_cheer = int((Global.secret["bets"] as Dictionary).get(int(e["slot"]), -1))
		secret_id = str(Global.secret["id"])
		total_laps = 1
	elif online:
		next_secret = str(cfg.get("next", ""))
	elif Global.mode == Global.Mode.CUP:
		next_secret = Global.draw_secret()

	if online:
		multiplayer.peer_disconnected.connect(_on_peer_left)
		NetworkManager.disconnected_from_host.connect(_on_server_lost)
	Transition.hold = true
	var began: int = Time.get_ticks_msec()
	await _step(0.1)
	if secret_id != "":
		await SecretLib.ensure(secret_id, 25.0)
	_build_track(int(cfg.get("track", Global.track_index)))
	print("CARGA pista %d ms" % (Time.get_ticks_msec() - began))
	await _step(0.4)
	var slots: Array[Dictionary] = _build_slots(cfg)
	await _spawn_karts(slots)
	_setup_mode()

	if player != null:
		hud = HUD_SCENE.instantiate()
		add_child(hud)
		hud.call("bind", self) # HUDController.bind(game)
	elif secret_id != "" and not NetworkManager.is_headless():
		var tv := SpectatorHUD.new()
		add_child(tv)
		tv.bind(self)
		hud = tv
	if next_secret != "":
		SecretLib.fetch(next_secret) # vai baixando a pista secreta durante a corrida

	loaded = true
	print("CARGA total %d ms" % (Time.get_ticks_msec() - began))
	if Global.rehearsal == "filme":
		if hud != null:
			(hud as CanvasLayer).visible = false
		await _wait_smooth()
		Transition.hold = false
		var crew := FilmCrew.new()
		add_child(crew)
		crew.roll(self)
		return
	_start_sequence()
	if Global.rehearsal == "itens":
		_show_items()
	if Global.rehearsal == "podio" or Global.rehearsal in ["portal", "torcida"] and next_secret != "":
		if Global.rehearsal == "torcida":
			player.race_progress = -9.0 # chega em último
		await get_tree().create_timer(3.0).timeout
		lap_manager._end_race()


## Ensaio dos itens: usa um a um, com um rival por perto, para conferir as imagens.
func _show_items() -> void:
	while player.controls_locked:
		await get_tree().physics_frame
	await get_tree().create_timer(3.0, false, true).timeout
	for what in Global.rehearsal_items:
		player.invuln_timer = 0.0
		var rival: KartController = karts[0] if karts[0] != player else karts[1]
		rival.global_position = track.path.point_at(player.path_dist + 11.0) + track.path.right_at(player.path_dist + 11.0) * player.lateral + Vector3.UP * 0.3
		rival.invuln_timer = 0.0
		rival.refresh_path_position()
		match what:
			"p", "v": # poder do jogador / de um rival contra o jogador
				var behind: bool = Global.rehearsal_power in ["farao", "olaf"]
				if what == "v":
					behind = not behind
				var spot: float = player.path_dist + (-11.0 if behind else 15.0)
				rival.global_position = track.path.point_at(spot) + track.path.right_at(spot) * player.lateral + Vector3.UP * 0.3
				rival.velocity = player.velocity
				rival.speed = player.speed
				rival.refresh_path_position()
				rival.held_item = ItemDefs.Type.OVO
				player.held_item = ItemDefs.Type.DISCO if what == "v" else 0
				var who: KartController = player if what == "p" else rival
				who.power_id = Global.rehearsal_power
				who.power_shots = 1
				who.use_power()
			"g":
				player.spin_out(1.5, true)
			"r":
				player.slow_down(3.0)
			"s":
				player.get_stuck()
			"t":
				player.velocity.y = 9.0
				player.airborne = true
				player.do_trick()
			"i":
				player.held_item = 1 + Global.rehearsal_items.find("i")
			_:
				player.held_item = int(what)
				player.use_item()
		print("ENSAIO ", what)
		await get_tree().create_timer(2.6, false, true).timeout


## Carrega em etapas: entre uma e outra a tela atualiza a barra (o servidor não tem tela).
func _step(value: float) -> void:
	if NetworkManager.dedicated:
		return
	Transition.progress(value)
	await get_tree().process_frame


## Espera o aparelho parar de engasgar (as primeiras imagens da pista são as mais pesadas).
func _wait_smooth() -> void:
	if NetworkManager.is_headless():
		return
	Transition.progress(1.0)
	var began: int = Time.get_ticks_msec()
	var last: int = began
	var good: int = 0
	while good < 8 and last - began < 6000:
		await get_tree().process_frame
		var now: int = Time.get_ticks_msec()
		good = good + 1 if now - last < 120 else 0
		last = now


func _exit_tree() -> void:
	Transition.hold = false
	if NetworkManager.race == self:
		NetworkManager.race = null


func _on_server_lost() -> void:
	Global.goto_online() # a tela online mostra o motivo


# ===================================================================== montagem

func _build_track(index: int) -> void:
	if secret_id != "":
		track = TrackSecret.make(secret_id)
		add_child(track)
		return
	var path: String = TrackCatalog.ARENA_SCENE if is_battle else str(TrackCatalog.info(index)["scene"])
	track = (load(path) as PackedScene).instantiate() as TrackBase
	add_child(track)


## Lista de largada: { stats, peer, human }  (peer 0 = bot; offline: peer -1 = jogador local)
func _build_slots(cfg: Dictionary) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if online:
		for s in cfg["slots"]:
			slots.append({"stats": Global.get_racer(str(s["racer"])), "peer": int(s["peer"]), "name": str(s["name"]), "slot": int(s.get("slot", slots.size()))})
		return slots
	if secret_id != "":
		for f: Dictionary in Global.secret["finalists"]:
			slots.append({"stats": f["stats"], "peer": -1 if bool(f["is_player"]) else 0, "name": str(f["name"]), "slot": int(f["slot"])})
		return slots
	var player_stats: RacerStats = Global.selected_racer if Global.selected_racer != null else Global.racers[0]
	var opponents: Array[RacerStats] = Global.pick_opponents()
	var opp: int = 0
	var player_slot: int = PLAYER_GRID_SLOT
	if Global.mode == Global.Mode.CHALLENGE and str(Global.challenge.get("type", "")) == "place":
		player_slot = Global.TOTAL_RACERS - 1 # "largue em último"
	for slot in Global.TOTAL_RACERS:
		if slot == player_slot:
			slots.append({"stats": player_stats, "peer": -1, "name": player_stats.display_name})
		elif opp < opponents.size():
			slots.append({"stats": opponents[opp], "peer": 0, "name": opponents[opp].display_name})
			opp += 1
	return slots


func _spawn_karts(slots: Array[Dictionary]) -> void:
	var karts_root := Node3D.new()
	karts_root.name = "Karts"
	add_child(karts_root)
	var my_id: int = multiplayer.get_unique_id() if online else 1
	for i in slots.size():
		var s: Dictionary = slots[i]
		var peer: int = int(s["peer"])
		var local_human: bool = (peer == -1) or (online and peer == my_id and not NetworkManager.dedicated)
		var kart: KartController
		if local_human:
			kart = PLAYER_SCENE.instantiate() as KartController
			player = kart
		else:
			kart = AI_SCENE.instantiate() as KartController
			if online:
				# humanos remotos e bots de OUTRO anfitrião são só recebidos pela rede
				kart.is_remote = not (peer == 0 and is_host)
		kart.name = "Kart_%d" % i
		kart.net_slot = int(s.get("slot", i))
		kart.stats = s["stats"] as RacerStats
		kart.is_human = peer != 0
		kart.racer_name = str(s["name"])
		if online:
			kart.set_multiplayer_authority(peer if peer > 0 else 1)
		if not local_human and peer == 0:
			kart.speed_mult = kart.stats.ai_skill * Global.ai_speed()
		kart.offroad_factor = track.offroad_factor
		kart.path = null if is_battle else track.path
		kart.transform = track.start_transforms[i]
		karts_root.add_child(kart)
		if secret_id == "naves" and kart.visuals != null:
			kart.visuals.wear_ship(kart.stats)
		if is_battle:
			var ai: Node = kart.get_node_or_null("KartAI")
			if ai != null:
				ai.set("battle_mode", true)
		karts.append(kart)
		await _step(0.4 + 0.55 * float(i + 1) / float(slots.size()))
	for k in karts:
		k.refresh_path_position()


func _setup_mode() -> void:
	if is_battle:
		battle = BattleManager.new()
		battle.name = "BattleManager"
		add_child(battle)
		battle.setup(karts)
		battle.net_client = online and not is_host
		battle.countdown_tick.connect(_on_countdown_tick)
		battle.battle_finished.connect(_on_finished)
		return
	checkpoints = CheckpointSystem.new()
	checkpoints.name = "CheckpointSystem"
	add_child(checkpoints)
	checkpoints.setup(track.path, karts, total_laps)
	lap_manager = LapManager.new()
	lap_manager.name = "LapManager"
	add_child(lap_manager)
	lap_manager.online = online
	lap_manager.net_client = online and not is_host
	if secret_id != "":
		lap_manager.close_rule = LapManager.Close.SECRET
	elif next_secret != "":
		lap_manager.close_rule = LapManager.Close.PORTAL
	lap_manager.setup(karts, checkpoints, total_laps, track.path)
	lap_manager.countdown_tick.connect(_on_countdown_tick)
	lap_manager.race_finished.connect(_on_finished)
	if Global.mode == Global.Mode.CHALLENGE and player != null:
		challenge_tracker = ChallengeTracker.new()
		add_child(challenge_tracker)
		challenge_tracker.setup(Global.challenge, player)


# ===================================================================== largada

func _start_sequence() -> void:
	await _wait_smooth()
	Transition.hold = false
	await _present()
	if not online:
		_begin()
		return
	if is_host:
		# espera todos carregarem a pista (celular fraco demora), com limite
		var since: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - since < int(WAIT_ALL * 1000.0) and not _all_ready():
			await get_tree().process_frame
		_begin()
		for id in _ready_peers:
			NetworkManager.race_send_go(int(id))
	else:
		# repete até a largada: o servidor pode ainda estar carregando a pista dele
		if hud != null:
			hud.call("show_waiting")
		var tries: int = 0
		while not _started and tries < 30:
			NetworkManager.race_send_ready()
			tries += 1
			await get_tree().create_timer(1.0).timeout
		_begin() # garantia caso o sinal do anfitrião se perca


## Música da pista e apresentação (pista, nome e pilotos). Quem está pronto entra na contagem.
func _present() -> void:
	AudioManager.play_music(_song())
	if player == null or NetworkManager.is_headless() or Global.rehearsal == "itens":
		await get_tree().create_timer(0.8).timeout
		return
	if _started:
		return # online: a largada já foi dada
	hud.visible = false
	_intro = RaceIntro.new()
	add_child(_intro)
	var lines: PackedStringArray = []
	var title: String = "Batalha de Balões"
	if secret_id != "":
		title = str((SecretTracks.DATA[secret_id] as Dictionary)["nome"])
		lines.append("Corrida secreta - 1 volta")
	elif is_battle:
		lines.append("O último com balões vence!")
	else:
		var index: int = int(NetworkManager.config.get("track", 0)) if online else Global.track_index
		title = TrackCatalog.track_name(index)
		var what: String = "%d voltas" % total_laps
		if Global.mode == Global.Mode.CUP and not online:
			what = "Copa - corrida %d de %d - %s" % [Global.cup_stage + 1, Global.cup_tracks.size(), what]
		lines.append(what)
		var best: float = Save.best_time(TrackCatalog.track_id(index))
		if best > 0.0:
			lines.append("Seu recorde: %s" % Global.format_time(best))
	_intro.play(track, karts, is_battle, online or secret_id != "", title, lines)
	await _intro.finished
	_intro = null
	if hud != null:
		hud.visible = true


func _song() -> String:
	if is_battle:
		return "batalha"
	if secret_id != "":
		return TrackCatalog.music(secret_id)
	return TrackCatalog.music(TrackCatalog.track_id(int(NetworkManager.config.get("track", 0)) if online else Global.track_index))


func _all_ready() -> bool:
	for id in NetworkManager.participants:
		if id != 1 and not _ready_peers.has(id):
			return false
	return true


func begin_race() -> void:
	_begin()


func _begin() -> void:
	if _started or not loaded:
		return
	_started = true
	if _intro != null:
		_intro.finish() # online: todo mundo larga junto
	if battle != null:
		battle.start_countdown()
	else:
		lap_manager.start_countdown()


func _on_countdown_tick(value: int) -> void:
	if value > 0:
		AudioManager.play_sfx("beep")
	else:
		AudioManager.play_sfx("go")


func _physics_process(delta: float) -> void:
	if not loaded:
		return
	if is_battle:
		return
	# os perigos seguem o relógio da corrida (antes da largada, um relógio próprio)
	if lap_manager.clock > LapManager.NOT_STARTED:
		track.path.clock = lap_manager.clock
	else:
		track.path.clock += delta
	if online and is_host:
		_step_broadcast(delta)
	_band_timer += delta
	if _band_timer < 0.5 or lap_manager == null or not lap_manager.running or not is_host:
		return
	_band_timer = 0.0
	# Rubber band: bots atrás aceleram um pouco, bots muito à frente aliviam.
	var lead: float = 0.0
	if player != null:
		lead = player.race_progress
	else:
		var people: bool = karts.any(func(k: KartController) -> bool: return k.is_human)
		for k in karts: # servidor: os bots acompanham a pessoa mais à frente
			if k.is_human or not people:
				lead = maxf(lead, k.race_progress)
	for k in karts:
		if k.is_player or k.is_remote or not k.is_multiplayer_authority() and online:
			continue
		if k.get_node_or_null("KartAI") == null:
			continue
		var diff: float = lead - k.race_progress # > 0 = atrás de quem lidera
		k.speed_mult = k.stats.ai_skill * Global.ai_speed() * clampf(1.0 + diff * 0.55, 0.92, 1.12)


# ===================================================================== fim

func _on_finished(results: Array) -> void:
	if _concluded:
		return
	if online and not is_host:
		_conclude(results) # reserva: o resultado oficial do servidor não chegou a tempo
		return
	if online:
		var arr: Array = []
		for e in results:
			arr.append({"slot": int(e["slot"]), "place": int(e["place"]), "time": float(e["time"]), "score_text": str(e.get("score_text", ""))})
		NetworkManager.race_broadcast_results(arr)
	_conclude(results)


func _conclude(results: Array) -> void:
	if _concluded:
		return
	_concluded = true
	var typed: Array[Dictionary] = []
	typed.assign(results)
	if secret_id != "":
		_conclude_secret(typed)
		return
	Global.race_results = typed
	if online and is_host:
		for e in typed:
			_give_points(int(e["slot"]), Global.CUP_POINTS[clampi(int(e["place"]) - 1, 0, Global.CUP_POINTS.size() - 1)])
	if not online:
		Global.record_race(typed)
		_save_progress(typed)
	if next_secret != "" and typed.size() >= 3:
		_open_portal(typed)
		return
	_leave_race()


func _leave_race() -> void:
	await get_tree().create_timer(1.5).timeout
	if NetworkManager.dedicated:
		await get_tree().create_timer(12.0).timeout
		NetworkManager.return_to_lobby()
		return
	Global.goto_podium()


# ===================================================================== portal e corrida secreta

func _give_points(slot: int, amount: int) -> void:
	var k: KartController = kart_by_slot(slot)
	if k != null and k.is_human:
		NetworkManager.add_points(k.get_multiplayer_authority(), amount)


## Fim da corrida normal: o portal se abre, os três entram e os outros escolhem para quem torcer.
func _open_portal(results: Array[Dictionary]) -> void:
	Global.set_secret(next_secret, results)
	AudioManager.stop_music(1.5)
	var my_slot: int = player.net_slot if player != null else -1
	var began: int = Time.get_ticks_msec()
	if not NetworkManager.is_headless():
		await get_tree().create_timer(0.4).timeout
		if hud != null:
			hud.queue_free()
			hud = null
		var root: Node3D = get_node("Karts") as Node3D
		root.visible = false
		root.process_mode = Node.PROCESS_MODE_DISABLED
		AudioManager.set_engine(0.0, false)
		var show := PortalShow.new()
		add_child(show)
		show.play(track.path, Global.secret["finalists"])
		await show.finished
		AudioManager.play_music(TrackCatalog.music(next_secret))
		var cheer := CheerScreen.new()
		cheer.setup(next_secret, Global.secret["finalists"], my_slot, CHEER_WAIT if online else 0.0)
		cheer.chosen.connect(_on_cheer)
		add_child(cheer)
		if not online:
			await cheer.finished
	if not online:
		Global.fill_bets()
		Global.goto_secret_race()
		return
	if is_host:
		await get_tree().create_timer(PORTAL_WAIT + CHEER_WAIT - float(Time.get_ticks_msec() - began) / 1000.0).timeout
		Global.fill_bets()
		NetworkManager.start_secret(_secret_config())
		return
	await get_tree().create_timer(60.0).timeout # reserva: o servidor não chamou
	Global.goto_podium()


## O jogador escolheu para quem torcer.
func _on_cheer(slot: int) -> void:
	if player == null:
		return
	Global.secret["bets"][player.net_slot] = slot
	if online and not is_host:
		NetworkManager.race_send_event("cheer", player.net_slot, [slot])


func _is_finalist(slot: int) -> bool:
	if Global.secret.is_empty():
		return false
	for f: Dictionary in Global.secret["finalists"]:
		if int(f["slot"]) == slot:
			return true
	return false


## Servidor: tudo o que os aparelhos precisam para montar a corrida secreta.
func _secret_config() -> Dictionary:
	var base: Array = []
	var slots: Array = []
	for e: Dictionary in Global.secret["base"]:
		var k: KartController = kart_by_slot(int(e["slot"]))
		var peer: int = k.get_multiplayer_authority() if k != null and k.is_human else 0
		var item: Dictionary = {
			"slot": int(e["slot"]), "racer": (e["stats"] as RacerStats).id, "name": str(e["name"]),
			"peer": peer, "place": int(e["place"]), "time": float(e["time"]),
		}
		base.append(item)
		if int(e["place"]) <= 3:
			slots.append(item)
	return {"battle": false, "track": 0, "laps": 1, "secret": str(Global.secret["id"]), "slots": slots, "base": base, "bets": Global.secret["bets"]}


## Online: todos (até quem perdeu o resultado) montam a mesma lista a partir do que o servidor mandou.
func _secret_from_config(cfg: Dictionary) -> void:
	var base: Array[Dictionary] = []
	var me: int = NetworkManager.my_id() if not NetworkManager.dedicated else -1
	for b: Dictionary in cfg["base"]:
		base.append({
			"slot": int(b["slot"]), "stats": Global.get_racer(str(b["racer"])), "name": str(b["name"]), "place": int(b["place"]),
			"time": float(b["time"]), "is_player": int(b["peer"]) == me, "score_text": "", "peer": int(b["peer"]),
		})
	Global.set_secret(str(cfg["secret"]), base)
	Global.secret["bets"] = cfg["bets"]
	for e in base:
		if bool(e["is_player"]):
			my_cheer = int((cfg["bets"] as Dictionary).get(int(e["slot"]), -1))


func _conclude_secret(results: Array[Dictionary]) -> void:
	var order: Array[Dictionary] = []
	for r in results:
		for e: Dictionary in Global.secret["base"]:
			if int(e["slot"]) == int(r["slot"]):
				order.append(e)
	if not order.is_empty():
		Global.finish_secret(order)
		if online and is_host:
			var points: Dictionary = Global.secret_result["points"]
			for e: Dictionary in Global.secret["base"]:
				if points.has(int(e["slot"])) and int(e["peer"]) != 0:
					NetworkManager.add_points(int(e["peer"]), int(points[int(e["slot"])]))
	_leave_race()


func _save_progress(typed: Array[Dictionary]) -> void:
	Global.challenge_result = {}
	if player == null:
		return
	if not is_battle and Global.mode != Global.Mode.CHALLENGE and is_finite(player.best_lap):
		Global.new_record = Save.submit_time(TrackCatalog.track_id(Global.track_index), player.best_lap)
	if challenge_tracker != null:
		var res: Dictionary = challenge_tracker.evaluate(player.place, player.finish_time, player.finished)
		Global.challenge_result = res
		if bool(res["done"]):
			Save.mark_challenge(str(Global.challenge["id"]))


# ===================================================================== rede (RPCs do jogo)

func kart_by_slot(slot: int) -> KartController:
	for k in karts:
		if k.net_slot == slot:
			return k
	return null


# ---- clientes falam só com o servidor; o servidor repassa (ver NetworkManager, "mensagens da corrida").
# Posições: cada jogador manda o próprio kart e o servidor junta todos em um pacote só, 15x/s.
# Eventos: "item" (item lançado), "power" (poder do piloto), "hit" (item acertou alguém), "takeover" (kart virou bot).

var _fresh: Dictionary = {} # slot -> último estado recebido e ainda não repassado
var _cast_t: float = 0.0
var _power_at: Dictionary = {} # slot -> quando usou o poder (ninguém usa sem parar)


func is_peer_ready(id: int) -> bool:
	return _ready_peers.has(id)


func on_peer_ready(id: int) -> void:
	_ready_peers[id] = true
	if _started:
		NetworkManager.race_send_go(id)


## Jogador -> servidor.
func send_state(data: PackedFloat32Array) -> void:
	if online and not is_host and not _concluded:
		NetworkManager.race_send_state(data)


func on_state_up(sender: int, data: PackedFloat32Array) -> void:
	if data.size() != KartController.NET_FLOATS:
		return
	for v in data:
		if not is_finite(v):
			return
	var k: KartController = kart_by_slot(int(data[0]))
	if k == null or not k.is_remote or k.get_multiplayer_authority() != sender:
		return # só o dono do kart pode mandar o estado dele
	k.apply_net_state(data)
	_fresh[k.net_slot] = data


## Servidor -> todos: um pacote com os bots e com os jogadores que mandaram novidade.
func _step_broadcast(delta: float) -> void:
	_cast_t += delta
	if _cast_t < KartController.NET_INTERVAL or _concluded:
		return
	_cast_t = fmod(_cast_t, KartController.NET_INTERVAL)
	# o 1º número é o relógio da largada/corrida, para todos largarem no mesmo instante
	var pack := PackedFloat32Array([lap_manager.clock if lap_manager != null else LapManager.NOT_STARTED])
	for k in karts:
		if not k.is_remote:
			pack.append_array(k.net_payload())
		elif _fresh.has(k.net_slot):
			pack.append_array(_fresh[k.net_slot] as PackedFloat32Array)
	_fresh.clear()
	if pack.size() > 0:
		NetworkManager.race_broadcast_states(pack)


func on_states(data: PackedFloat32Array) -> void:
	if not loaded or data.is_empty():
		return
	if lap_manager != null and data[0] > LapManager.NOT_STARTED:
		_begin()
		lap_manager.sync_clock(data[0])
	var at: int = 1
	while at + KartController.NET_FLOATS <= data.size():
		var k: KartController = kart_by_slot(int(data[at]))
		if k != null:
			k.apply_net_state(data, at)
		at += KartController.NET_FLOATS


## Envia um evento. Em qualquer aparelho, chame sempre este método.
func send_net(kind: String, slot: int, data: Array) -> void:
	if not online:
		return
	if is_host:
		NetworkManager.race_broadcast_event(kind, slot, data, 0)
	else:
		NetworkManager.race_send_event(kind, slot, data)


func on_event_up(sender: int, kind: String, slot: int, data: Array) -> void:
	if not _ready_peers.has(sender) or data.is_empty() or not (data[0] is int):
		return
	if kind == "item":
		var k: KartController = kart_by_slot(slot)
		if k == null or k.get_multiplayer_authority() != sender or data.size() != 2 or not (data[1] is int):
			return
	elif kind == "power":
		var who: KartController = kart_by_slot(slot)
		if who == null or who.get_multiplayer_authority() != sender or data.size() != 3 or not (data[1] is int) or not (data[2] is int):
			return
		if int(data[1]) == slot or int(data[2]) < 0 or int(data[2]) > ItemDefs.COUNT:
			return
		var wait: int = 250 if PowerDefs.shots(who.power_id) > 1 else 4000
		var now: int = Time.get_ticks_msec()
		if now - int(_power_at.get(slot, -99999)) < wait:
			return
		_power_at[slot] = now
	elif kind == "cheer":
		var fan: KartController = kart_by_slot(slot)
		if _concluded and secret_id == "" and fan != null and fan.get_multiplayer_authority() == sender and not _is_finalist(slot) and _is_finalist(int(data[0])):
			Global.secret["bets"][slot] = int(data[0])
		return
	elif kind != "hit":
		return
	on_event(kind, slot, data)
	NetworkManager.race_broadcast_event(kind, slot, data, sender)


func on_event(kind: String, slot: int, data: Array) -> void:
	var k: KartController = kart_by_slot(slot)
	if kind == "item" and k != null:
		ItemDefs.spawn(k, int(data[0]), int(data[1]))
	elif kind == "power" and k != null and data.size() == 3:
		PilotPower.spawn(k, kart_by_slot(int(data[1])), int(data[2]))
	elif kind == "hit":
		for n in get_tree().get_nodes_in_group("net_items"):
			if int(n.get("net_id")) == int(data[0]):
				n.call("spend_hit")
	elif kind == "takeover" and k != null:
		k.set_multiplayer_authority(1)
		k.is_human = false


func on_results(arr: Array) -> void:
	var out: Array[Dictionary] = []
	for e in arr:
		var k: KartController = kart_by_slot(int(e["slot"]))
		if k == null:
			continue
		out.append({
			"slot": int(e["slot"]), "stats": k.stats, "name": k.shown_name(), "place": int(e["place"]),
			"time": float(e["time"]), "is_player": k.is_player, "score_text": str(e["score_text"]),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["place"]) < int(b["place"]))
	_conclude(out)


func _on_peer_left(id: int) -> void:
	on_peer_left(id)


## Servidor: um jogador saiu no meio da corrida e o kart dele vira bot.
func on_peer_left(id: int) -> void:
	if not is_host:
		return
	_ready_peers.erase(id)
	for k in karts:
		if k.is_human and k.get_multiplayer_authority() == id:
			k.set_multiplayer_authority(1)
			k.is_remote = false
			k.is_human = false
			k.speed_mult = k.stats.ai_skill * Global.ai_speed()
			_fresh.erase(k.net_slot)
			NetworkManager.race_broadcast_event("takeover", k.net_slot, [0], 0)
	if lap_manager != null:
		lap_manager.on_human_left()
