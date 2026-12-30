extends Node
## Efeitos procedurais (sem arquivos .wav) e músicas de assets/musica (de músicos de verdade, ver MUSICAS.md):
##  - Motor: um ciclo de onda gerado uma vez e tocado em loop; o tom (pitch_scale) segue a velocidade.
##    (Gerar o som amostra por amostra a cada quadro falhava no navegador e ficava "quebrado".)
##  - SFX: AudioStreamWAV sintetizado uma vez no início (beeps, itens, batidas...).

const MIX_RATE: int = 22050
const SFX_VOICES: int = 8

var sfx: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0

## Período da onda do motor em amostras -> frequência base ~59.9 Hz.
const ENGINE_PERIOD: int = 368
const ENGINE_BASE_FREQ: float = 22050.0 / 368.0

var _engine_player: AudioStreamPlayer
var _engine_freq: float = 50.0
var _engine_vol: float = 0.0
var _target_freq: float = 50.0
var _target_vol: float = 0.0
var sfx_volume: float = 1.0
var engine_volume: float = 1.0

## Música: toca em loop, uma de cada vez. No navegador quem toca é tools/musica.js.
const MUSIC_DB: float = -6.0
## nome do arquivo em assets/musica -> [começo e fim da repetição (s), título, autor]
const SONGS: Dictionary = {
	"menu": [10.963, 66.134, "Funked Up", "Joth"],
	"escolha": [0.050, 33.650, "Offline (Pause Menu Music I)", "Cleyton Kauffman"],
	"podio": [0.050, 62.947, "Racing Game Result", "MintoDog"],
	"batalha": [0.050, 68.179, "Fight for Better Future", "nene"],
	"vila": [22.434, 79.463, "Midnight Cruiser", "Zane Little Music"],
	"acapulco": [10.731, 63.231, "Funky House", "Of Far Different Nature"],
	"bruxa": [0.050, 128.050, "Darkness Road (Remake)", "MintoDog"],
	"ferro": [18.765, 121.889, "Plomo", "LushoGames"],
	"fiorde": [0.050, 60.470, "Black Diamond", "Joth"],
	"tiranos": [0.050, 85.764, "Joyful Jungle", "MintoDog"],
	"saturno": [6.969, 75.556, "Hyper Ultra Racing", "cynicmusic"],
	"templo": [1.536, 57.536, "Darbuka Delight", "Adiutorium"],
	"naves": [0.050, 85.868, "Fever Stadium", "MintoDog"],
	"castelo": [0.050, 59.127, "Hallow Quest", "Zane Little Music"],
	"dinos": [0.050, 72.050, "Krakatoa", "Kistol"],
	"submersa": [22.666, 114.826, "Liquid Flame", "Of Far Different Nature"],
	"doces": [0.050, 102.907, "Blossom Mountain (Remake)", "MintoDog"],
	"brinquedos": [0.375, 101.029, "Rhythm Factory", "Zane Little Music"],
	"vulcao": [0.050, 120.050, "Hot Roadway (Remake)", "MintoDog"],
	"videogame": [0.050, 68.637, "Dizzy Racing", "Zane Little Music"],
}
var music_volume: float = 0.7
var _music: AudioStreamPlayer    # só fora do navegador
var _web_music: JavaScriptObject # window.FendaMusica
var _music_name: String = ""
var _music_level: float = -1.0   # último volume enviado ao navegador
var _music_fade: float = 0.0     # 0 = mudo, 1 = normal
var _music_goal: float = 0.0
var _music_rate: float = 1.0     # segundos para subir ou sumir
var _page_cb: JavaScriptObject   # navegador: a página foi escondida ou voltou


## Lê o volume salvo (Opções) e aplica no barramento principal.
func apply_settings() -> void:
	var master: float = float(Save.get_setting("vol_master", 0.9))
	sfx_volume = float(Save.get_setting("vol_sfx", 1.0))
	engine_volume = float(Save.get_setting("vol_engine", 1.0))
	music_volume = float(Save.get_setting("vol_music", 0.7))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master, 0.0001)))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if NetworkManager.is_headless():
		return # servidor não toca som
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_voices.append(p)
	_build_sfx()
	_setup_engine()
	_setup_music()
	apply_settings()


# ---------------------------------------------------------------- música

func _setup_music() -> void:
	if OS.has_feature("web"):
		_web_music = JavaScriptBridge.get_interface("FendaMusica")
		# trocou de aba ou bloqueou o celular: silêncio até voltar
		_page_cb = JavaScriptBridge.create_callback(_on_page_change)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _page_cb)
		return
	_music = AudioStreamPlayer.new()
	add_child(_music)


func _on_page_change(_args: Array) -> void:
	_engine_player.stream_paused = bool(JavaScriptBridge.get_interface("document").hidden)


## Toca a música `track_name` (ver SONGS). Se já for a atual, só continua.
func play_music(track_name: String) -> void:
	if not SONGS.has(track_name):
		return
	var info: Array = SONGS[track_name]
	if _web_music != null:
		_music_name = track_name
		_send_music_volume()
		_web_music.tocar(track_name, float(info[0]), float(info[1]))
		return
	if _music == null:
		return
	_music_goal = 1.0
	_music_rate = 0.5
	if _music_name == track_name and _music.playing:
		_music.pitch_scale = 1.0
		return
	var file: String = "res://assets/musica/%s.mp3" % track_name
	if not ResourceLoader.exists(file):
		return
	_music_name = track_name
	var song: AudioStreamMP3 = load(file) as AudioStreamMP3
	song.loop = true
	song.loop_offset = float(info[0])
	_music.stream = song
	_music.pitch_scale = 1.0
	_music_fade = 1.0
	_music.volume_db = _music_db()
	_music.play()


## Navegador: já vai baixando a música que vem a seguir.
func fetch_music(track_name: String) -> void:
	if _web_music != null and SONGS.has(track_name):
		_web_music.preparar(track_name)


## Some aos poucos.
func stop_music(seconds: float = 0.6) -> void:
	if _web_music != null:
		_web_music.calar(seconds)
		_music_name = ""
	_music_goal = 0.0
	_music_rate = maxf(seconds, 0.05)


## Última volta: a mesma música, mais rápida.
func rush_music() -> void:
	if _web_music != null:
		_web_music.ritmo(1.09)
	elif _music != null:
		_music.pitch_scale = 1.09


func _music_db() -> float:
	var quiet: float = 0.35 if get_tree().paused else 1.0 # menu de pausa: música baixinha
	return MUSIC_DB + linear_to_db(maxf(music_volume * quiet, 0.0001))


## O volume geral entra na conta porque essa música não passa pelo barramento do Godot.
func _send_music_volume() -> void:
	var level: float = snappedf(db_to_linear(_music_db() + AudioServer.get_bus_volume_db(0)), 0.0001)
	if level != _music_level:
		_music_level = level
		_web_music.volume(level)


func _update_music(delta: float) -> void:
	if _web_music != null:
		_send_music_volume()
		return
	if _music == null or not _music.playing:
		return
	_music_fade = move_toward(_music_fade, _music_goal, delta / _music_rate)
	_music.volume_db = _music_db() + linear_to_db(maxf(_music_fade, 0.0001))
	if _music_fade <= 0.0 and _music_goal <= 0.0:
		_music.stop()
		_music_name = ""


# ---------------------------------------------------------------- SFX

func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sfx.has(sfx_name) or _voices.is_empty():
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stream = sfx[sfx_name] as AudioStream
	p.volume_db = volume_db - 6.0 + linear_to_db(maxf(sfx_volume, 0.0001))
	p.pitch_scale = pitch
	p.play()


## Som de algo que aconteceu com um kart: alto se for perto do jogador, baixo ou mudo se for longe.
func play_near(sfx_name: String, source: Node3D, reach: float = 45.0, pitch: float = 1.0) -> void:
	for node in get_tree().get_nodes_in_group("karts"):
		if node.get("is_player") == true:
			var d: float = (node as Node3D).global_position.distance_to(source.global_position)
			if d < reach:
				play_sfx(sfx_name, -14.0 * d / reach, pitch)
			return
	play_sfx(sfx_name, -6.0, pitch)


func _synth(duration: float, gen: Callable) -> AudioStreamWAV:
	var n: int = int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t: float = float(i) / MIX_RATE
		var v: float = clampf(float(gen.call(t, float(i) / float(n))), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.stereo = false
	w.data = data
	return w


func _build_sfx() -> void:
	# Contagem regressiva
	sfx["beep"] = _synth(0.22, func(t: float, p: float) -> float:
		return sin(TAU * 660.0 * t) * 0.55 * (1.0 - p))
	sfx["go"] = _synth(0.55, func(t: float, p: float) -> float:
		return (sin(TAU * 1320.0 * t) * 0.5 + sin(TAU * 1980.0 * t) * 0.2) * (1.0 - p * p))
	# Caixa de item: arpejo ascendente
	sfx["pickup"] = _synth(0.3, func(t: float, p: float) -> float:
		var f: float = 520.0 * pow(2.0, floorf(p * 4.0) / 4.0 * 1.5)
		return (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.28 * (1.0 - p))
	# Turbo (foguete / drift)
	sfx["boost"] = _synth(0.7, func(t: float, p: float) -> float:
		var f: float = 180.0 + 700.0 * p
		return (sin(TAU * f * t) * 0.35 + (randf() * 2.0 - 1.0) * 0.3) * sin(p * PI))
	# Batida
	sfx["hit"] = _synth(0.35, func(t: float, p: float) -> float:
		return (sin(TAU * (130.0 - 90.0 * p) * t) * 0.8 + (randf() * 2.0 - 1.0) * 0.4 * (1.0 - p)) * pow(1.0 - p, 1.5))
	# Giro / rodopio
	sfx["spin"] = _synth(0.8, func(t: float, p: float) -> float:
		return sin(TAU * (300.0 + 180.0 * sin(t * 28.0)) * t) * 0.4 * (1.0 - p))
	# Arremesso
	sfx["throw"] = _synth(0.25, func(t: float, p: float) -> float:
		return (randf() * 2.0 - 1.0) * 0.4 * sin(p * PI))
	# Gosma
	sfx["gosma"] = _synth(0.45, func(t: float, p: float) -> float:
		return (randf() * 2.0 - 1.0) * 0.5 * pow(1.0 - p, 2.0))
	# Faísca de drift (nível subiu)
	sfx["tick"] = _synth(0.09, func(t: float, p: float) -> float:
		return sin(TAU * 1500.0 * t) * 0.4 * (1.0 - p))
	# Volta completada
	sfx["lap"] = _synth(0.6, func(t: float, p: float) -> float:
		var f: float = 523.0 if p < 0.33 else (659.0 if p < 0.66 else 784.0)
		return (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.25 * (1.0 - p * 0.6))
	# Chegada
	sfx["finish"] = _synth(1.2, func(t: float, p: float) -> float:
		var f: float = 392.0 if p < 0.2 else (523.0 if p < 0.4 else (659.0 if p < 0.6 else 784.0))
		return (sin(TAU * f * t) * 0.4 + sin(TAU * f * 2.0 * t) * 0.15) * (1.0 - p * 0.8))
	# Porta-fantasma: vidro quebrando
	sfx["vidro"] = _synth(0.8, func(t: float, p: float) -> float:
		var ring: float = sin(TAU * 2350.0 * t) * 0.3 + sin(TAU * 3170.0 * t) * 0.22 + sin(TAU * 4490.0 * t) * 0.16
		return (ring * (0.6 + 0.4 * sin(t * 170.0)) + (randf() * 2.0 - 1.0) * 0.7 * pow(1.0 - p, 3.0)) * pow(1.0 - p, 2.2))
	# Martelo do Trovão
	sfx["trovao"] = _synth(1.0, func(t: float, p: float) -> float:
		return (sin(TAU * (75.0 - 40.0 * p) * t) * 0.7 + (randf() * 2.0 - 1.0) * (0.9 if p < 0.12 else 0.35 * (0.6 + 0.4 * sin(t * 43.0)))) * pow(1.0 - p, 1.6))
	# Bola de Neve: gelo se formando
	sfx["gelo"] = _synth(0.6, func(t: float, p: float) -> float:
		return (sin(TAU * (1900.0 + 900.0 * p) * t) * 0.25 + sin(TAU * 3300.0 * t) * 0.15 + (randf() * 2.0 - 1.0) * 0.35 * pow(1.0 - p, 4.0)) * (1.0 - p))
	# Relógio do Tempo: tique-taque que vai ficando grave
	sfx["relogio"] = _synth(1.2, func(t: float, p: float) -> float:
		var beat: float = fmod(p * 5.0, 1.0)
		return sin(TAU * (900.0 - 620.0 * p) * t) * 0.5 * pow(1.0 - beat, 5.0) + sin(TAU * (260.0 - 170.0 * p) * t) * 0.25 * (1.0 - p))
	# Escudo Rúnico
	sfx["escudo"] = _synth(0.7, func(t: float, p: float) -> float:
		return (sin(TAU * 523.0 * t) + sin(TAU * 784.0 * t) + sin(TAU * 1046.0 * t) * p) * 0.22 * sin(p * PI))
	# Filhote de dino
	sfx["dino"] = _synth(0.45, func(t: float, p: float) -> float:
		var f: float = 620.0 + 380.0 * sin(p * PI) + 60.0 * sin(t * 190.0)
		return (fmod(t * f, 1.0) * 2.0 - 1.0) * 0.32 * sin(p * PI))
	# Gelatina
	sfx["boing"] = _synth(0.45, func(t: float, p: float) -> float:
		return sin(TAU * (150.0 + 260.0 * p + 50.0 * sin(t * 60.0)) * t) * 0.6 * (1.0 - p))
	# Caindo no buraco
	sfx["queda"] = _synth(0.9, func(t: float, p: float) -> float:
		return sin(TAU * (820.0 - 330.0 * p) * t) * 0.4 * (1.0 - p * 0.7))
	# Portal
	sfx["portal_abre"] = _synth(2.6, func(t: float, p: float) -> float:
		var hum: float = sin(TAU * (48.0 + 34.0 * p) * t) * 0.55 + sin(TAU * (97.0 + 70.0 * p) * t + sin(t * 9.0) * 2.0) * 0.25
		return (hum + (randf() * 2.0 - 1.0) * 0.22 * (0.4 + 0.6 * sin(t * 31.0))) * minf(p * 5.0, 1.0) * minf((1.0 - p) * 3.0, 1.0))
	sfx["portal_entra"] = _synth(0.6, func(t: float, p: float) -> float:
		return (sin(TAU * (240.0 + 900.0 * p * p) * t) * 0.4 + (randf() * 2.0 - 1.0) * 0.3) * sin(PI * minf(p * 1.6, 1.0)) * (1.0 - p * 0.4))
	# Poderes: rugido, vento, pedra rolando, raio do disco voador e medidor cheio
	sfx["rugido"] = _synth(1.0, func(t: float, p: float) -> float:
		var f: float = 95.0 + 70.0 * sin(p * PI) + 9.0 * sin(t * 130.0)
		return ((fmod(t * f, 1.0) * 2.0 - 1.0) * 0.6 + (randf() * 2.0 - 1.0) * 0.3) * minf(p * 9.0, 1.0) * (1.0 - p) * 1.3)
	sfx["vento"] = _synth(1.0, func(t: float, p: float) -> float:
		return ((randf() * 2.0 - 1.0) * (0.35 + 0.2 * sin(t * 17.0)) + sin(TAU * (300.0 + 160.0 * sin(t * 5.0)) * t) * 0.1) * sin(p * PI))
	sfx["pedra"] = _synth(0.9, func(t: float, p: float) -> float:
		return (sin(TAU * 52.0 * t) * 0.6 + (randf() * 2.0 - 1.0) * 0.4) * (0.45 + 0.55 * absf(sin(t * 24.0))) * (1.0 - p))
	sfx["abduz"] = _synth(1.0, func(t: float, p: float) -> float:
		return (sin(TAU * (320.0 + 420.0 * p) * t + 5.0 * sin(t * 45.0)) * 0.38 + sin(TAU * 110.0 * t) * 0.2) * sin(p * PI))
	sfx["poder"] = _synth(0.45, func(t: float, p: float) -> float:
		var f: float = [659.0, 880.0, 1318.0][mini(int(p * 4.0), 2)]
		return (sin(TAU * f * t) * 0.35 + sin(TAU * f * 2.0 * t) * 0.12) * (1.0 - p))
	# Botões de menu
	sfx["click"] = _synth(0.08, func(t: float, p: float) -> float:
		return sin(TAU * 880.0 * t) * 0.35 * (1.0 - p))


# ---------------------------------------------------------------- Motor

## Gera o loop do motor com a mesma mistura da versão original (serra + quadrada + ronco grave na
## metade da frequência). O loop tem número inteiro de ciclos para emendar sem estalo.
func _setup_engine() -> void:
	var cycles: int = 30 # par: o ronco (metade da frequência) também fecha certinho
	var n: int = ENGINE_PERIOD * cycles
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ph: float = float(i % ENGINE_PERIOD) / float(ENGINE_PERIOD)
		var saw: float = ph * 2.0 - 1.0
		var sq: float = 1.0 if ph < 0.5 else -1.0
		var rumble: float = sin(TAU * float(i) / float(ENGINE_PERIOD * 2))
		var v: float = saw * 0.5 + sq * 0.2 + rumble * 0.3
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_engine_player = AudioStreamPlayer.new()
	_engine_player.stream = w
	_engine_player.volume_db = -80.0
	add_child(_engine_player)
	_engine_player.play()


## ratio: 0 (parado) .. ~1.2 (turbo). active=false silencia o motor.
func set_engine(ratio: float, active: bool) -> void:
	_target_freq = 48.0 + 120.0 * clampf(ratio, 0.0, 1.3)
	_target_vol = (0.35 + 0.25 * clampf(ratio, 0.0, 1.0)) * engine_volume if active else 0.0


func _process(delta: float) -> void:
	if _engine_player == null:
		return
	_update_music(delta)
	var target: float = 0.0 if get_tree().paused else _target_vol
	_engine_freq = lerpf(_engine_freq, _target_freq, clampf(delta * 8.0, 0.0, 1.0))
	_engine_vol = lerpf(_engine_vol, target, clampf(delta * 6.0, 0.0, 1.0))
	_engine_player.pitch_scale = clampf(_engine_freq / ENGINE_BASE_FREQ, 0.5, 4.0)
	_engine_player.volume_db = linear_to_db(maxf(_engine_vol, 0.0001)) - 12.0
