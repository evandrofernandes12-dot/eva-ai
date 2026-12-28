extends Node
## Online. Duas formas de jogar:
##  - Servidor oficial (WebSocket/wss): funciona no navegador e em qualquer aparelho. É o padrão.
##  - Sala na rede local (ENet/UDP): só em PC/tablet/celular nativo, com busca automática de salas.
##
## Modelo: o servidor (dedicado ou um jogador no modo LAN) repassa o estado de cada kart a todos.
## Cada jogador simula o próprio kart e envia o estado 15x/s. Bots são simulados pelo servidor.

signal lobby_updated
signal connected_ok
signal connect_failed
signal disconnected_from_host
signal rooms_updated
signal connecting_status(message: String)

## Mude a cada alteração que afete a rede. Cliente e servidor precisam ter a mesma versão.
const GAME_VERSION: String = "4.0"
## Endereço do servidor oficial (Render). Troque pelo endereço real depois de criar o serviço.
const DEFAULT_SERVER_URL: String = "wss://chavinhos-kart.onrender.com"
const PORT: int = 47320
const DISCOVERY_PORT: int = 47321
const MAX_HUMANS: int = 8
## Servidor dedicado: depois do primeiro PRONTO, espera no máximo isto pelos outros.
const READY_WAIT: float = 25.0
const ALL_READY_WAIT: float = 4.0
## Trava de segurança: nenhuma corrida segura a sala por mais que isto.
const RACE_WATCHDOG: float = 600.0
## Sinal de vida: quem fica este tempo em silêncio (tela apagada, sem internet) sai da sala.
const PING_EVERY: float = 5.0
const SILENCE_LIMIT: float = 60.0

var active: bool = false
var is_host: bool = false
var dedicated: bool = false
var room_name: String = "Sala"
var players: Dictionary = {}   # peer_id -> { name, racer, ready }
var settings: Dictionary = {"battle": false, "track": 0, "laps": 3}
var config: Dictionary = {}    # configuração da corrida em andamento
var rooms: Dictionary = {}     # ip -> { name, port, count, seen }
var racing: bool = false
## Peers que estão na corrida atual (quem entra no meio espera na sala).
var participants: Array[int] = []
## Contagem para a largada mostrada na sala (-1 = parada).
var start_in: float = -1.0
var dedicated_laps: int = 3
var ready_wait: float = READY_WAIT # o teste automático encurta
var close_time: float = LapManager.ONLINE_CLOSE_TIME
var _race_elapsed: float = 0.0
var last_error: String = ""
## GameManager da corrida aberta neste aparelho (null fora da corrida). As mensagens da corrida
## passam por aqui, que existe sempre, e não pela cena, que cada aparelho carrega no seu tempo.
var race: Node
var _last_seen: Dictionary = {} # peer_id -> ms da última mensagem
var _ping_t: float = 0.0

var _my_name: String = "Jogador"
var _my_racer: String = "brunhild"
var _udp_tx: PacketPeerUDP
var _udp_rx: PacketPeerUDP
var _bcast_t: float = 0.0
var _retry_addr: String = ""
var _retry_left: int = 0


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)


## Sem tela (servidor ou teste automático): pula malhas, cenário e som.
static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func is_web() -> bool:
	return OS.has_feature("web")


func my_id() -> int:
	return multiplayer.get_unique_id() if active else 1


# ===================================================================== conexão

## Sala na rede local (somente nativo). Retorna código de erro.
func host_game(room: String, player_name: String, racer_id: String) -> int:
	if is_web():
		return ERR_UNAVAILABLE
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err: int = peer.create_server(PORT, MAX_HUMANS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	active = true
	is_host = true
	dedicated = false
	room_name = room if room != "" else "Sala de %s" % player_name
	players = {1: {"name": player_name, "racer": racer_id, "ready": true}}
	_start_broadcast()
	lobby_updated.emit()
	return OK


## Servidor oficial: roda com `--headless -- --server` (ver Dockerfile). Usa WebSocket para
## o navegador conseguir conectar. Na nuvem a porta vem da variável PORT.
func host_dedicated() -> int:
	leave()
	var port: int = PORT
	var env_port: String = OS.get_environment("PORT")
	if env_port != "":
		port = int(env_port)
	var peer := WebSocketMultiplayerPeer.new()
	var err: int = peer.create_server(port)
	if err != OK:
		push_error("Não foi possível abrir a porta %d" % port)
		return err
	multiplayer.multiplayer_peer = peer
	active = true
	is_host = true
	dedicated = true
	room_name = "Servidor Fenda Kart"
	players = {}
	settings = {"battle": false, "track": 0, "laps": 3}
	# o plano gratuito tem pouca CPU: 30 passos por segundo bastam para os bots
	Engine.max_fps = 30
	Engine.physics_ticks_per_second = 30
	print("Servidor dedicado (WebSocket) ouvindo na porta ", port, " - versão ", GAME_VERSION)
	return OK


## address: "" ou "oficial" = servidor oficial; ws(s)://... ; host (no navegador vira wss://host);
## IP ou IP:porta (somente nativo, rede local, via ENet).
## retries: novas tentativas automáticas se falhar (o servidor gratuito "dorme" e demora a acordar).
func join_game(address: String, player_name: String, racer_id: String, retries: int = 0) -> int:
	leave()
	_retry_addr = address
	_retry_left = retries
	_my_name = player_name
	_my_racer = racer_id
	last_error = ""
	var addr: String = address.strip_edges()
	if addr == "" or addr == "oficial":
		addr = DEFAULT_SERVER_URL
	var peer: MultiplayerPeer
	var err: int
	if addr.begins_with("ws://") or addr.begins_with("wss://"):
		var ws := WebSocketMultiplayerPeer.new()
		err = ws.create_client(addr)
		peer = ws
	elif is_web():
		var ws2 := WebSocketMultiplayerPeer.new()
		err = ws2.create_client("wss://" + addr)
		peer = ws2
	else:
		var host: String = addr
		var port: int = PORT
		if ":" in host:
			var parts: PackedStringArray = host.split(":")
			host = parts[0]
			port = int(parts[1])
		var enet := ENetMultiplayerPeer.new()
		err = enet.create_client(host, port)
		peer = enet
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	active = true
	is_host = false
	dedicated = false
	return OK


func leave() -> void:
	_retry_addr = ""
	_retry_left = 0
	_close_peer()


func _close_peer() -> void:
	stop_discovery()
	_udp_tx = null
	if multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	active = false
	is_host = false
	dedicated = false
	racing = false
	players = {}
	config = {}
	participants.clear()
	_last_seen.clear()
	start_in = -1.0


func _on_connected() -> void:
	# Só vira "conectado" quando o servidor aceita (_net_welcome), para mostrar erros de versão.
	_net_register.rpc_id(1, _my_name, _my_racer, GAME_VERSION)


func _on_connection_failed() -> void:
	if _retry_left > 0:
		var addr: String = _retry_addr
		var left: int = _retry_left - 1
		_close_peer()
		connecting_status.emit("Acordando o servidor... (pode levar até 1 minuto)")
		await get_tree().create_timer(4.0).timeout
		if _retry_addr == addr: # ninguém cancelou nesse meio-tempo
			join_game(addr, _my_name, _my_racer, left)
		return
	leave()
	if last_error == "":
		last_error = "Não consegui conectar. Verifique o endereço e a internet."
	connect_failed.emit()


func _on_server_gone() -> void:
	leave()
	last_error = "A conexão com o servidor caiu."
	disconnected_from_host.emit()


func _on_peer_disconnected(id: int) -> void:
	if not is_host:
		return
	_last_seen.erase(id)
	participants.erase(id)
	if players.has(id):
		players.erase(id)
		_sync()
	if dedicated and racing and participants.is_empty():
		return_to_lobby() # não sobrou ninguém: libera a sala


func _kick_later(id: int) -> void:
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if multiplayer.multiplayer_peer != null and multiplayer.get_peers().has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id))


# ===================================================================== lobby

func set_my_racer(racer_id: String) -> void:
	_my_racer = racer_id
	if not active:
		return
	if is_host and not dedicated:
		players[1]["racer"] = racer_id
		_sync()
	elif not is_host:
		_net_set_racer.rpc_id(1, racer_id)


func set_ready(value: bool) -> void:
	if active and not is_host:
		_net_set_ready.rpc_id(1, value)


## Voto na pista da próxima corrida do servidor (-1 = sorteio).
func set_vote(track: int) -> void:
	if active and not is_host:
		_net_set_vote.rpc_id(1, track)


## Quantos votos cada pista tem: { índice: votos }. Com only_ready, só de quem vai correr.
func track_votes(only_ready: bool = false) -> Dictionary:
	var votes: Dictionary = {}
	for id in players:
		var v: int = int(players[id].get("vote", -1))
		if v >= 0 and (not only_ready or bool(players[id]["ready"])):
			votes[v] = int(votes.get(v, 0)) + 1
	return votes


## A mais votada; empate é decidido na sorte. Sem votos: qualquer uma.
func _pick_track() -> int:
	var votes: Dictionary = track_votes(true)
	if votes.is_empty():
		return randi() % TrackCatalog.count()
	var top: int = votes.values().max()
	var best: Array = votes.keys().filter(func(k: int) -> bool: return votes[k] == top)
	return int(best.pick_random())


func set_settings(s: Dictionary) -> void:
	if not is_host:
		return
	settings = s
	_sync()


func _sync() -> void:
	lobby_updated.emit()
	if active and is_host:
		_net_sync.rpc(players, settings, room_name, racing, start_in)


@rpc("any_peer", "call_remote", "reliable")
func _net_register(pname: String, racer_id: String, version: String) -> void:
	if not is_host:
		return
	var id: int = multiplayer.get_remote_sender_id()
	if version != GAME_VERSION:
		_net_rejected.rpc_id(id, "Versão diferente (sua %s, servidor %s). Atualize a página (Ctrl+F5)." % [version, GAME_VERSION])
		_kick_later(id)
		return
	if players.size() >= MAX_HUMANS:
		_net_rejected.rpc_id(id, "Sala cheia. Tente de novo em instantes.")
		_kick_later(id)
		return
	players[id] = {"name": _clean_name(pname), "racer": Global.get_racer(racer_id).id, "ready": false, "vote": -1}
	_last_seen[id] = Time.get_ticks_msec()
	_net_welcome.rpc_id(id)
	_sync()


func _clean_name(raw: String) -> String:
	var n: String = raw.strip_edges().strip_escapes().substr(0, 16)
	return n if n != "" else "Jogador"


@rpc("authority", "call_remote", "reliable")
func _net_welcome() -> void:
	connected_ok.emit()


@rpc("authority", "call_remote", "reliable")
func _net_rejected(msg: String) -> void:
	last_error = msg
	leave()
	connect_failed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _net_set_racer(racer_id: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host and players.has(id):
		players[id]["racer"] = Global.get_racer(racer_id).id
		_sync()


@rpc("any_peer", "call_remote", "reliable")
func _net_set_ready(value: bool) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host and players.has(id):
		players[id]["ready"] = value
		_sync()


@rpc("any_peer", "call_remote", "reliable")
func _net_set_vote(track: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host and players.has(id):
		players[id]["vote"] = clampi(track, -1, TrackCatalog.count() - 1)
		_sync()


@rpc("authority", "call_remote", "reliable")
func _net_sync(p: Dictionary, s: Dictionary, room: String, in_race: bool, starts_in: float) -> void:
	racing = in_race
	start_in = starts_in
	players = p
	settings = s
	room_name = room
	lobby_updated.emit()


# ===================================================================== início / fim da corrida

func start_race() -> void:
	if not active or not is_host or racing or (players.is_empty() and not dedicated):
		return
	racing = true
	start_in = -1.0
	_race_elapsed = 0.0
	participants.clear()
	var used: Dictionary = {}
	var slots: Array = []
	for id in players:
		var info: Dictionary = players[id]
		if dedicated and not bool(info["ready"]):
			continue # quem não marcou PRONTO fica na sala
		participants.append(int(id))
		used[str(info["racer"])] = true
		slots.append({"peer": int(id), "racer": str(info["racer"]), "name": str(info["name"])})
	var pool: Array[RacerStats] = []
	pool.append_array(Global.racers)
	pool.shuffle()
	for r in pool:
		if slots.size() >= Global.TOTAL_RACERS:
			break
		if not used.has(r.id):
			slots.append({"peer": 0, "racer": r.id, "name": r.display_name})
			used[r.id] = true
	slots.shuffle()
	var cfg: Dictionary = {
		"battle": false,  # Batalha de Balões ainda não é online
		"track": int(settings["track"]),
		"laps": int(settings["laps"]),
		"slots": slots,
		"next": Global.draw_secret(), # pista secreta desta rodada: os aparelhos já vão baixando
	}
	if dedicated:
		cfg["track"] = _pick_track()
		cfg["laps"] = dedicated_laps
	config = cfg
	Global.mode = Global.Mode.ONLINE
	for id in participants:
		if id != 1:
			_net_begin_race.rpc_id(id, cfg)
	_sync()
	Global.goto_race()


@rpc("authority", "call_remote", "reliable")
func _net_begin_race(cfg: Dictionary) -> void:
	config = cfg
	racing = true
	Global.mode = Global.Mode.ONLINE
	if cfg.has("secret"):
		Global.goto_secret_race()
	else:
		Global.goto_race()


## Servidor: leva todo mundo da corrida normal para a corrida secreta (três correm, os outros assistem).
func start_secret(cfg: Dictionary) -> void:
	if not is_host or not racing:
		return
	_race_elapsed = 0.0
	config = cfg
	for id in participants:
		if id != 1:
			_net_begin_race.rpc_id(id, cfg)
	Global.goto_secret_race()


## Pontos somados enquanto a pessoa estiver na sala.
func add_points(id: int, amount: int) -> void:
	if is_host and players.has(id):
		players[id]["pts"] = int(players[id].get("pts", 0)) + amount


## Anfitrião: todos voltam para a sala.
func return_to_lobby() -> void:
	if not active:
		Global.goto_lobby()
		return
	if not is_host:
		return
	racing = false
	for id in players:
		if not dedicated:
			players[id]["ready"] = int(id) == 1
		elif participants.has(int(id)): # quem esperava na sala continua PRONTO
			players[id]["ready"] = false
	participants.clear()
	_net_return_lobby.rpc()
	_sync()
	Global.goto_lobby()


@rpc("authority", "call_remote", "reliable")
func _net_return_lobby() -> void:
	racing = false
	var scene: Node = get_tree().current_scene
	if scene != null and scene.scene_file_path == Global.SCENE_LOBBY:
		return # já estava na sala esperando
	Global.goto_lobby()


# ===================================================================== mensagens da corrida

## Servidor: envia só para quem está nesta corrida e já carregou a pista.
func _race_peers() -> Array[int]:
	var out: Array[int] = []
	if race == null:
		return out
	for id in multiplayer.get_peers():
		if participants.has(id) and bool(race.call("is_peer_ready", id)):
			out.append(id)
	return out


func race_send_ready() -> void:
	_race_ready.rpc_id(1)


func race_send_go(id: int) -> void:
	_race_go.rpc_id(id)


func race_send_state(data: PackedFloat32Array) -> void:
	_race_state_up.rpc_id(1, data)


func race_broadcast_states(data: PackedFloat32Array) -> void:
	for id in _race_peers():
		_race_states.rpc_id(id, data)


func race_send_event(kind: String, slot: int, data: Array) -> void:
	_race_event_up.rpc_id(1, kind, slot, data)


func race_broadcast_event(kind: String, slot: int, data: Array, except: int) -> void:
	for id in _race_peers():
		if id != except:
			_race_event.rpc_id(id, kind, slot, data)


func race_broadcast_results(arr: Array) -> void:
	for id in _race_peers():
		_race_results.rpc_id(id, arr)


@rpc("any_peer", "call_remote", "reliable")
func _race_ready() -> void:
	if is_host and race != null:
		race.call("on_peer_ready", multiplayer.get_remote_sender_id())


@rpc("authority", "call_remote", "reliable")
func _race_go() -> void:
	if race != null:
		race.call("begin_race")


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _race_state_up(data: PackedFloat32Array) -> void:
	if not is_host:
		return
	var id: int = multiplayer.get_remote_sender_id()
	_last_seen[id] = Time.get_ticks_msec()
	if race != null:
		race.call("on_state_up", id, data)


@rpc("authority", "call_remote", "unreliable_ordered")
func _race_states(data: PackedFloat32Array) -> void:
	if race != null:
		race.call("on_states", data)


@rpc("any_peer", "call_remote", "reliable")
func _race_event_up(kind: String, slot: int, data: Array) -> void:
	if is_host and race != null:
		race.call("on_event_up", multiplayer.get_remote_sender_id(), kind, slot, data)


@rpc("authority", "call_remote", "reliable")
func _race_event(kind: String, slot: int, data: Array) -> void:
	if race != null:
		race.call("on_event", kind, slot, data)


@rpc("authority", "call_remote", "reliable")
func _race_results(arr: Array) -> void:
	if race != null:
		race.call("on_results", arr)


@rpc("any_peer", "call_remote", "reliable")
func _net_ping() -> void:
	if is_host:
		_last_seen[multiplayer.get_remote_sender_id()] = Time.get_ticks_msec()


## Cliente avisa que está vivo; servidor tira quem sumiu sem se despedir.
func _step_ping(delta: float) -> void:
	_ping_t += delta
	if _ping_t < PING_EVERY:
		return
	_ping_t = 0.0
	if not is_host:
		if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_net_ping.rpc_id(1)
		return
	var now: int = Time.get_ticks_msec()
	for id in players.keys():
		if int(id) != 1 and now - int(_last_seen.get(id, now)) > int(SILENCE_LIMIT * 1000.0):
			print("Sem sinal do jogador ", id, ": removido da sala")
			multiplayer.multiplayer_peer.disconnect_peer(int(id), true)
			_on_peer_disconnected(int(id)) # a saída forçada pode não emitir o sinal
			if race != null:
				race.call("on_peer_left", int(id))


# ===================================================================== descoberta de salas (LAN, nativo)

func local_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	if is_web():
		return out
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func start_discovery() -> void:
	stop_discovery()
	rooms.clear()
	if is_web():
		return
	_udp_rx = PacketPeerUDP.new()
	if _udp_rx.bind(DISCOVERY_PORT) != OK:
		_udp_rx = null


func stop_discovery() -> void:
	if _udp_rx != null:
		_udp_rx.close()
		_udp_rx = null


func _start_broadcast() -> void:
	_udp_tx = PacketPeerUDP.new()
	_udp_tx.set_broadcast_enabled(true)
	_udp_tx.set_dest_address("255.255.255.255", DISCOVERY_PORT)


func _process(delta: float) -> void:
	if _udp_tx != null and active and is_host and not racing:
		_bcast_t -= delta
		if _bcast_t <= 0.0:
			_bcast_t = 1.0
			var msg: String = "CHK1|%s|%d|%d" % [room_name.replace("|", " "), PORT, players.size()]
			_udp_tx.put_packet(msg.to_utf8_buffer())
	if _udp_rx != null:
		var changed: bool = false
		while _udp_rx.get_available_packet_count() > 0:
			var text: String = _udp_rx.get_packet().get_string_from_utf8()
			var ip: String = _udp_rx.get_packet_ip()
			var parts: PackedStringArray = text.split("|")
			if parts.size() >= 4 and parts[0] == "CHK1":
				rooms[ip] = {"name": parts[1], "port": int(parts[2]), "count": int(parts[3]), "seen": Time.get_ticks_msec()}
				changed = true
		var now: int = Time.get_ticks_msec()
		for ip in rooms.keys():
			if now - int(rooms[ip]["seen"]) > 4500:
				rooms.erase(ip)
				changed = true
		if changed:
			rooms_updated.emit()
	if active:
		_step_ping(delta)
	if dedicated and is_host:
		_dedicated_step(delta)
	elif start_in > 0.0:
		start_in = maxf(start_in - delta, 0.0) # no cliente é só o número mostrado na sala


## Servidor: larga 4 s depois de todos marcarem PRONTO, ou 25 s depois do primeiro PRONTO
## (só com quem estiver pronto), para ninguém parado travar a sala.
func _dedicated_step(delta: float) -> void:
	if racing:
		_race_elapsed += delta
		if _race_elapsed > RACE_WATCHDOG:
			print("Corrida longa demais: voltando para a sala")
			return_to_lobby()
		return
	var ready_count: int = 0
	for id in players:
		if bool(players[id]["ready"]):
			ready_count += 1
	if ready_count == 0:
		if start_in >= 0.0:
			start_in = -1.0
			_sync()
		return
	var limit: float = ALL_READY_WAIT if ready_count == players.size() else ready_wait
	if start_in < 0.0 or start_in > limit:
		start_in = limit
		_sync()
	start_in -= delta
	if start_in <= 0.0:
		start_race()
