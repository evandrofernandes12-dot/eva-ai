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
var _ready_peers: Dictionary = {}
var _started: bool = false
var _concluded: bool = false
var loaded: bool = false # pista e karts prontos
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

	if online:
		multiplayer.peer_disconnected.connect(_on_peer_left)
		NetworkManager.disconnected_from_host.connect(_on_server_lost)
	Transition.hold = true
	var began: int = Time.get_ticks_msec()
	await _step(0.1)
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

	loaded = true
	print("CARGA total %d ms" % (Time.get_ticks_msec() - began))
	_start_sequence()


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
	var path: String = TrackCatalog.ARENA_SCENE if is_battle else str(TrackCatalog.info(index)["scene"])
	track = (load(path) as PackedScene).instantiate() as TrackBase
	add_child(track)


## Lista de largada: { stats, peer, human }  (peer 0 = bot; offline: peer -1 = jogador local)
func _build_slots(cfg: Dictionary) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if online:
		for s in cfg["slots"]:
			slots.append({"stats": Global.get_racer(str(s["racer"])), "peer": int(s["peer"]), "name": str(s["name"])})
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
		kart.net_slot = i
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
	await get_tree().create_timer(0.8).timeout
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
	if is_battle or player == null and not online:
		return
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
		for k in karts: # servidor: os bots acompanham a pessoa mais à frente
			if k.is_human:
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
	Global.race_results = typed
	if not online:
		Global.record_race(typed)
		_save_progress(typed)
	await get_tree().create_timer(1.5).timeout
	if NetworkManager.dedicated:
		await get_tree().create_timer(12.0).timeout
		NetworkManager.return_to_lobby()
		return
	Global.goto_podium()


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
# Eventos: "item" (item lançado), "hit" (item acertou alguém), "takeover" (kart virou bot).

var _fresh: Dictionary = {} # slot -> último estado recebido e ainda não repassado
var _cast_t: float = 0.0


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
	elif kind != "hit":
		return
	on_event(kind, slot, data)
	NetworkManager.race_broadcast_event(kind, slot, data, sender)


func on_event(kind: String, slot: int, data: Array) -> void:
	var k: KartController = kart_by_slot(slot)
	if kind == "item" and k != null:
		ItemDefs.spawn(k, int(data[0]), int(data[1]))
	elif kind == "hit":
		for n in get_tree().get_nodes_in_group("net_items"):
			if int(n.get("net_id")) == int(data[0]):
				n.queue_free()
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
