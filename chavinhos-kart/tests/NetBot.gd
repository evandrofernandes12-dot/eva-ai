extends Node
## Jogador simulado para o teste do online. Uso:
##   godot --headless --path . -- --netbot nome=Ana modo=dirige url=ws://127.0.0.1:47999
## Modos: dirige | parado (larga e não anda) | espera (entra e nunca marca PRONTO) | sai (desiste no meio)
## Escreve linhas "BOT <nome> <evento> ..." que o online_test.sh confere.

var bot_name: String = "Bot"
var mode: String = "dirige"
var url: String = "ws://127.0.0.1:47999"
var _game: GameManager
var _marked: bool = false
var _said_wait: bool = false
var _race_t: float = 0.0
var _races: int = 0
var _max_lateral: float = 0.0
var _start_pos: Dictionary = {}
var _moved: Dictionary = {}
var _item_t: float = 0.0
var _power_t: float = 0.0
var _powers_seen: int = 0 # poderes usados por outros que apareceram aqui
var _podium_seen: bool = false
var _quitting: bool = false
var _cheered: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nome="):
			bot_name = a.trim_prefix("nome=")
		elif a.begins_with("modo="):
			mode = a.trim_prefix("modo=")
		elif a.begins_with("url="):
			url = a.trim_prefix("url=")
	NetworkManager.connected_ok.connect(func() -> void:
		say("conectado")
		Global.goto_lobby())
	NetworkManager.connect_failed.connect(func() -> void: say("falhou " + NetworkManager.last_error))
	NetworkManager.disconnected_from_host.connect(func() -> void: say("caiu"))
	await get_tree().create_timer(0.5).timeout
	NetworkManager.join_game(url, bot_name, Global.racers[randi() % Global.racers.size()].id, 5)


func say(text: String) -> void:
	print("BOT ", bot_name, " ", text)


func _physics_process(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene is Lobby:
		_podium_seen = false
		if NetworkManager.racing and not _said_wait:
			_said_wait = true
			say("sala_corrida_em_andamento")
		if not _marked and mode != "espera" and NetworkManager.players.has(NetworkManager.my_id()):
			_marked = true
			NetworkManager.set_vote(1 if mode == "sai" else 4) # Caio perde a votação
			NetworkManager.set_ready(true)
			say("pronto")
		return
	if scene is Podium and not _podium_seen:
		_podium_seen = true
		_marked = false
		_report()
		return
	var g: GameManager = scene as GameManager
	if _quitting:
		if scene is MenuController:
			say("no_menu")
			get_tree().quit()
		return
	if g == null or not g.loaded:
		return
	if g.secret_id != "": # corrida secreta: corre se for finalista, senão só assiste
		if g != _game:
			_game = g
			say("secreta id=%s %s torcida=%d" % [g.secret_id, "correndo" if g.player != null else "assistindo", g.my_cheer])
		if g.player != null and g.lap_manager.running and mode == "dirige":
			_drive(g.player, delta)
		return
	if g.player == null:
		return
	if g._concluded:
		if not _cheered and not Global.secret.is_empty() and not g._is_finalist(g.player.net_slot):
			_cheered = true
			g._on_cheer(int(Global.secret["finalists"][1]["slot"]))
			say("torceu slot=%d" % int(Global.secret["finalists"][1]["slot"]))
		return
	if g != _game:
		_game = g
		_cheered = false
		_races += 1
		_race_t = 0.0
		_max_lateral = 0.0
		_powers_seen = 0
		for k in g.karts:
			if k.is_remote:
				k.power_used.connect(func(_id: String) -> void: _powers_seen += 1)
		_moved.clear()
		_start_pos.clear()
		say("na_pista corrida=%d pista=%d" % [_races, int(NetworkManager.config["track"])])
		if mode == "parado": # aparelho fraco: engasga 2 s bem na contagem
			g.lap_manager.countdown_tick.connect(func(v: int) -> void:
				if v == 3:
					OS.delay_msec(2000))
		g.lap_manager.race_started.connect(func() -> void:
			var ahead: float = 0.0
			for k in g.karts:
				if k.is_remote:
					ahead = maxf(ahead, k._net_pos.distance_to(g.track.start_transforms[k.net_slot].origin))
			say("largou frente=%.1f" % ahead))
	if not g.lap_manager.running:
		return
	_race_t += delta
	for k in g.karts:
		_max_lateral = maxf(_max_lateral, absf(k.lateral))
		if not _start_pos.has(k):
			_start_pos[k] = k.global_position
		elif k.global_position.distance_to(_start_pos[k]) > 15.0:
			_moved[k] = true
	if mode == "sai" and _race_t > 6.0:
		say("saindo")
		_quitting = true
		g.hud.call("_quit_to_menu") # o botão do menu de pausa
		return
	if mode == "dirige":
		_drive(g.player, delta)


func _drive(k: KartController, delta: float) -> void:
	var d: float = k.path_dist + 12.0 + absf(k.speed) * 0.5
	var to: Vector3 = k.path.point_at(d) - k.global_position
	var b: Basis = k.global_transform.basis
	var steer: float = clampf(atan2(to.dot(b.x), to.dot(-b.z)) * 1.8, -1.0, 1.0)
	Input.action_press("accelerate", 1.0)
	Input.action_press("steer_right", maxf(steer, 0.0))
	Input.action_press("steer_left", maxf(-steer, 0.0))
	_item_t += delta
	if _item_t > 3.0:
		_item_t = 0.0
		k.use_item()
	_power_t += delta
	if _power_t > 6.0:
		_power_t = 0.0
		k.power_shots = 1
		k.use_power()


func _report() -> void:
	var names := PackedStringArray()
	for e in Global.race_results:
		names.append("%d:%s" % [int(e["place"]), str(e["name"])])
	say("resultado corrida=%d karts=%d mexeram=%d poderes=%d lateral_max=%.1f tempo=%.0f [%s]" % [
		_races, Global.race_results.size(), _moved.size(), _powers_seen, _max_lateral, _race_t, ", ".join(names)])
	if Global.secret_result.is_empty():
		say("secreta SEM RESULTADO")
	else:
		say("secreta venceu=%s id=%s acertou=%s" % [Global.secret_result["winner"]["name"], Global.secret_result["id"], Global.secret_result["my_hit"]])
