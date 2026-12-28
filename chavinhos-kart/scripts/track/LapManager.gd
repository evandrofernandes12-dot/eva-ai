class_name LapManager
extends Node
## Máquina de estados da corrida: contagem regressiva, cronômetro, voltas, ranking e resultados.

signal countdown_tick(value: int) # 3, 2, 1, 0 (0 = VAI!)
signal race_started
signal lap_completed(kart: KartController, lap: int, lap_time: float)
signal final_lap(kart: KartController)
signal kart_finished(kart: KartController, place: int, time: float)
signal race_finished(results: Array)

const FINISH_GRACE_TIME: float = 4.0 # tempo extra depois do jogador cruzar a chegada
## Online: quando o primeiro kart chega, os outros têm este tempo para terminar.
const ONLINE_CLOSE_TIME: float = 40.0

const NOT_STARTED: float = -99.0

signal closing_started(seconds: float)

var online: bool = false
var net_client: bool = false # online: quem encerra é o servidor
var _close_in: float = -1.0
## Quando a corrida acaba: NORMAL = todos chegam ou acaba o tempo; PORTAL = quando três chegam;
## SECRET = logo depois do vencedor.
enum Close { NORMAL, PORTAL, SECRET }
var close_rule: int = Close.NORMAL

var total_laps: int = 3
var karts: Array[KartController] = []
var checkpoints: CheckpointSystem
var path: TrackPath
var race_time: float = 0.0
## Relógio da largada: -3 a 0 na contagem e positivo na corrida. Online ele segue o servidor.
var clock: float = NOT_STARTED
var _shown: int = 4
var _last_ms: int = 0
var running: bool = false
var is_over: bool = false
var finished_order: Array[KartController] = []
var _lap_start: Dictionary = {}


func setup(ks: Array[KartController], cps: CheckpointSystem, laps: int, p: TrackPath) -> void:
	karts = ks
	checkpoints = cps
	total_laps = laps
	path = p
	for k in karts:
		_lap_start[k] = 0.0
	checkpoints.lap_crossed.connect(_on_lap_crossed)


func start_countdown() -> void:
	clock = -3.0
	_last_ms = Time.get_ticks_msec()


## Online o relógio usa o tempo real: se o aparelho engasgar, a contagem pula em vez de atrasar.
func _process(delta: float) -> void:
	if clock == NOT_STARTED:
		return
	var now: int = Time.get_ticks_msec()
	clock += float(now - _last_ms) / 1000.0 if online else delta
	_last_ms = now
	var value: int = clampi(ceili(-clock), 0, 3)
	if value >= _shown:
		return
	_shown = value
	countdown_tick.emit(value)
	if value == 0:
		_go()


## Relógio do servidor. A mensagem sempre chega um pouco depois, então só adianta, nunca atrasa.
func sync_clock(server: float) -> void:
	if clock != NOT_STARTED and server > clock + 0.12:
		clock = server


func _go() -> void:
	running = true
	if online:
		race_time = maxf(clock, 0.0)
	for k in karts:
		k.release_start()
	race_started.emit()


func _physics_process(delta: float) -> void:
	if is_over:
		return
	if running:
		race_time += delta
	if _close_in > 0.0:
		_close_in -= delta
		if _close_in <= 0.0:
			_end_race()
			return
	_update_ranking() # antes da largada, o ranking segue a ordem do grid


func _update_ranking() -> void:
	var active: Array[KartController] = []
	for k in karts:
		if not k.finished:
			active.append(k)
	active.sort_custom(func(a: KartController, b: KartController) -> bool:
		return a.race_progress > b.race_progress)
	var place: int = finished_order.size() + 1
	for k in active:
		k.place = place
		place += 1


func _on_lap_crossed(kart: KartController, laps_done: int) -> void:
	if kart.finished:
		return
	var lap_time: float = race_time - float(_lap_start[kart])
	_lap_start[kart] = race_time
	kart.best_lap = minf(kart.best_lap, lap_time)
	lap_completed.emit(kart, laps_done, lap_time)
	if laps_done >= total_laps:
		_finish_kart(kart)
	elif laps_done == total_laps - 1:
		final_lap.emit(kart)
	if kart.is_player and laps_done < total_laps:
		AudioManager.play_sfx("lap")


func _finish_kart(kart: KartController) -> void:
	kart.finished = true
	kart.finish_time = race_time
	finished_order.append(kart)
	kart.place = finished_order.size()
	kart_finished.emit(kart, kart.place, race_time)
	if kart.is_player:
		AudioManager.play_sfx("finish")
	if close_rule != Close.NORMAL:
		_special_close()
	elif kart.is_player:
		if not online:
			get_tree().create_timer(FINISH_GRACE_TIME).timeout.connect(_end_race)
	if online and close_rule == Close.NORMAL:
		_update_online_close()
	if finished_order.size() >= karts.size() and not net_client:
		_end_race()


func _special_close() -> void:
	var seconds: float = NetworkManager.close_time # reserva: se os outros demorarem demais
	if close_rule == Close.SECRET:
		seconds = 4.5
	elif finished_order.size() >= 3:
		seconds = 1.3
	elif finished_order.size() > 1:
		return
	if net_client:
		seconds += 15.0
	_close_in = seconds if _close_in < 0.0 else minf(_close_in, seconds)


## Online: fecha 40 s depois da primeira chegada, ou logo depois que todas as pessoas chegarem.
## Assim, alguém parado não prende a sala. (O cliente espera 15 s a mais, só como reserva.)
func _update_online_close() -> void:
	var extra: float = 15.0 if net_client else 0.0
	if _close_in < 0.0:
		_close_in = NetworkManager.close_time + extra
		closing_started.emit(NetworkManager.close_time)
	if humans_racing() == 0:
		_close_in = minf(_close_in, FINISH_GRACE_TIME + extra)


func humans_racing() -> int:
	var n: int = 0
	for k in karts:
		if k.is_human and not k.finished:
			n += 1
	return n


## Servidor: alguém saiu; se não sobrou ninguém correndo, não espera os bots.
func on_human_left() -> void:
	if online and close_rule == Close.NORMAL and not net_client and running and humans_racing() == 0:
		_close_in = FINISH_GRACE_TIME if _close_in < 0.0 else minf(_close_in, FINISH_GRACE_TIME)


func _end_race() -> void:
	if is_over:
		return
	is_over = true
	running = false
	# estima o tempo de quem não terminou, pelo progresso restante
	var rest: Array[KartController] = []
	for k in karts:
		if not k.finished:
			rest.append(k)
	rest.sort_custom(func(a: KartController, b: KartController) -> bool:
		return a.race_progress > b.race_progress)
	var results: Array[Dictionary] = []
	for k in finished_order:
		results.append(_entry(k, k.place, k.finish_time))
	var next_place: int = finished_order.size() + 1
	for k in rest:
		var remaining: float = (float(total_laps) - k.race_progress) * path.length
		var est: float = race_time + remaining / maxf(k.stats.max_speed * 0.8, 10.0)
		results.append(_entry(k, next_place, est))
		next_place += 1
	race_finished.emit(results)


func _entry(k: KartController, place: int, time: float) -> Dictionary:
	return {
		"slot": k.net_slot,
		"stats": k.stats,
		"name": k.shown_name(),
		"place": place,
		"time": time,
		"is_player": k.is_player,
		"score_text": "",
	}
