extends Node
## Estado global: pilotos, modo de jogo, copa, desafios, resultados e navegação entre cenas.

signal racer_selected(stats: RacerStats)

enum Mode { QUICK, CUP, BATTLE, CHALLENGE, ONLINE }

const RACER_IDS: Array[String] = [
	"brunhild", "rexton", "runa", "ugo", "farao", "trixie", "cometa", "olaf", # elenco Fenda do Tempo
	"chaves", "chiquinha", "quico", "nhonho", "popis", "madruga",
	"jaiminho", "florinda", "girafales", "barriga", "bruxa",
]
const TOTAL_RACERS: int = 8
const DEFAULT_LAPS: int = 3
const CUP_LENGTH: int = 4
const CUP_POINTS: Array[int] = [15, 12, 10, 8, 6, 4, 2, 1]

const SCENE_MENU: String = "res://scenes/main/MainMenu.tscn"
const SCENE_SELECT: String = "res://scenes/ui/CharacterSelect.tscn"
const SCENE_TRACKS: String = "res://scenes/ui/TrackSelect.tscn"
const SCENE_CUP: String = "res://scenes/ui/CupSetup.tscn"
const SCENE_CHALLENGES: String = "res://scenes/ui/ChallengeSelect.tscn"
const SCENE_ONLINE: String = "res://scenes/ui/OnlineMenu.tscn"
const SCENE_LOBBY: String = "res://scenes/ui/Lobby.tscn"
const SCENE_RACE: String = "res://scenes/main/GameManager.tscn"
const SCENE_PODIUM: String = "res://scenes/ui/Podium.tscn"

var racers: Array[RacerStats] = []
var selected_racer: RacerStats
## Cada entrada: { stats, name, place, time, is_player, score_text }
var race_results: Array[Dictionary] = []

var mode: int = Mode.QUICK
var track_index: int = 0
var laps: int = DEFAULT_LAPS

# ---- Copa
var cup_stage: int = 0
var cup_tracks: Array[int] = [0, 1, 2, 3] # escolhidas pelo jogador, na ordem
var cup_points: Dictionary = {}       # id do piloto -> pontos
var cup_stats: Dictionary = {}        # id do piloto -> RacerStats
var cup_opponents: Array[RacerStats] = []

# ---- Desafio
var challenge: Dictionary = {}
var challenge_result: Dictionary = {}  # { done: bool, text: String }
var new_record: bool = false


func _ready() -> void:
	randomize()
	_tune_for_mobile()
	for id in RACER_IDS:
		var res: RacerStats = load("res://resources/racers/%s.tres" % id) as RacerStats
		if res != null:
			racers.append(res)
		else:
			push_warning("Piloto não encontrado: %s" % id)
	if not racers.is_empty():
		selected_racer = racers[0]
	if "--server" in OS.get_cmdline_args() or "--server" in OS.get_cmdline_user_args():
		call_deferred("_start_dedicated_server")
	elif "--simbot" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://tests/SimBot.gd"):
		var sim := Node.new() # corrida simulada do teste automático
		sim.set_script(load("res://tests/SimBot.gd"))
		add_child(sim)
	elif "--netbot" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://tests/NetBot.gd"):
		var bot := Node.new() # jogador simulado do teste automático (tests/online_test.sh)
		bot.set_script(load("res://tests/NetBot.gd"))
		add_child(bot)


## Celular e tablet: menos memória e menos pontos por quadro (os textos continuam nítidos).
func _tune_for_mobile() -> void:
	if not DisplayServer.is_touchscreen_available():
		return
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	var view: Viewport = get_viewport()
	view.msaa_3d = Viewport.MSAA_2X
	var big: float = maxf(DisplayServer.window_get_size().x, DisplayServer.window_get_size().y)
	view.scaling_3d_scale = clampf(1500.0 / maxf(big, 1.0), 0.55, 1.0)


func _start_dedicated_server() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--laps="):
			NetworkManager.dedicated_laps = maxi(int(a.trim_prefix("--laps=")), 1)
		elif a.begins_with("--espera="):
			NetworkManager.ready_wait = float(a.trim_prefix("--espera="))
		elif a.begins_with("--fecha="):
			NetworkManager.close_time = float(a.trim_prefix("--fecha="))
	NetworkManager.host_dedicated()
	goto_lobby()


func get_racer(id: String) -> RacerStats:
	for r in racers:
		if r.id == id:
			return r
	return racers[0]


## Dificuldade dos bots (Opções): 0 fácil, 1 normal, 2 difícil. Online é sempre normal.
func ai_level() -> int:
	return 1 if mode == Mode.ONLINE else clampi(int(Save.get_setting("ai_level", 1)), 0, 2)


func ai_speed() -> float:
	return [0.92, 1.0, 1.05][ai_level()]


func select_racer(stats: RacerStats) -> void:
	selected_racer = stats
	racer_selected.emit(stats)


## Adversários da corrida (na Copa, são os mesmos nas 4 etapas).
func pick_opponents() -> Array[RacerStats]:
	if mode == Mode.CUP and not cup_opponents.is_empty():
		return cup_opponents
	var pool: Array[RacerStats] = []
	for r in racers:
		if r != selected_racer:
			pool.append(r)
	pool.shuffle()
	var count: int = mini(TOTAL_RACERS - 1, pool.size())
	var picked: Array[RacerStats] = []
	picked.assign(pool.slice(0, count))
	return picked


# ===================================================================== modos

## Depois de escolher o piloto, cada modo segue seu caminho.
func after_character_select() -> void:
	match mode:
		Mode.QUICK:
			goto_tracks()
		Mode.CUP:
			goto_cup_setup()
		Mode.BATTLE:
			start_battle()
		Mode.CHALLENGE:
			start_challenge_race()
		_:
			goto_menu()


func start_quick(index: int, lap_count: int = DEFAULT_LAPS) -> void:
	mode = Mode.QUICK
	track_index = index
	laps = lap_count
	goto_race()


func start_cup(tracks: Array[int]) -> void:
	cup_tracks = tracks.duplicate()
	mode = Mode.CUP
	cup_stage = 0
	cup_points.clear()
	cup_stats.clear()
	cup_opponents.clear()
	cup_opponents = _random_opponents()
	track_index = cup_tracks[0]
	laps = DEFAULT_LAPS
	goto_race()


func start_battle() -> void:
	mode = Mode.BATTLE
	goto_race()


func start_challenge_race() -> void:
	mode = Mode.CHALLENGE
	track_index = int(challenge.get("track", 0))
	laps = int(challenge.get("laps", DEFAULT_LAPS))
	goto_race()


func _random_opponents() -> Array[RacerStats]:
	var pool: Array[RacerStats] = []
	for r in racers:
		if r != selected_racer:
			pool.append(r)
	pool.shuffle()
	var out: Array[RacerStats] = []
	out.assign(pool.slice(0, mini(TOTAL_RACERS - 1, pool.size())))
	return out


## Chamado ao fim de cada corrida (offline): soma os pontos da Copa.
func record_race(results: Array[Dictionary]) -> void:
	if mode != Mode.CUP:
		return
	for e in results:
		var st: RacerStats = e["stats"] as RacerStats
		var idx: int = clampi(int(e["place"]) - 1, 0, CUP_POINTS.size() - 1)
		cup_points[st.id] = int(cup_points.get(st.id, 0)) + CUP_POINTS[idx]
		cup_stats[st.id] = st


func cup_standings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in cup_points:
		var st: RacerStats = cup_stats[id] as RacerStats
		out.append({"stats": st, "name": st.display_name, "points": int(cup_points[id]), "is_player": st == selected_racer})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["points"]) > int(b["points"]))
	return out


func cup_has_next() -> bool:
	return cup_stage + 1 < cup_tracks.size()


func cup_next_race() -> void:
	cup_stage += 1
	track_index = cup_tracks[clampi(cup_stage, 0, cup_tracks.size() - 1)]
	goto_race()


# ===================================================================== navegação

func _go(path: String) -> void:
	get_tree().paused = false
	Transition.go(path)


func goto_menu() -> void:
	_go(SCENE_MENU)


func goto_select() -> void:
	_go(SCENE_SELECT)


func goto_tracks() -> void:
	_go(SCENE_TRACKS)


func goto_cup_setup() -> void:
	_go(SCENE_CUP)


func goto_challenges() -> void:
	_go(SCENE_CHALLENGES)


func goto_online() -> void:
	_go(SCENE_ONLINE)


func goto_lobby() -> void:
	_go(SCENE_LOBBY)


func goto_race() -> void:
	_go(SCENE_RACE)


func goto_podium() -> void:
	_go(SCENE_PODIUM)


static func format_time(t: float) -> String:
	var minutes: int = int(t) / 60
	var seconds: float = fmod(t, 60.0)
	return "%d:%06.3f" % [minutes, seconds]
