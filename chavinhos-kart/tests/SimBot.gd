extends Node
## Corrida simulada só com bots, 4x mais rápida: confere física e IA sem ninguém olhar. Uso:
##   godot --headless --path . -- --simbot pista=0      (0..3 pistas, 4 = Batalha de Balões)

const SPEED: int = 4
var _index: int = 0
var _game: GameManager
var _t: float = 0.0
var _stats: Dictionary = {}
var _done: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("pista="):
			_index = int(a.trim_prefix("pista="))
	Engine.time_scale = float(SPEED)
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 64
	process_physics_priority = 100
	await get_tree().create_timer(1.0).timeout
	if _index >= 4:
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
	if g == null:
		return
	if g != _game:
		_game = g
		_setup(g)
	for k in g.karts:
		var s: Dictionary = _stats[k.name]
		if k.controls_locked or k.finished or k.eliminated:
			continue
		s["n"] += 1
		if k.offroad:
			s["fora"] += 1
		if k.global_position.y > s["alt"]:
			s["alt"] = snappedf(k.global_position.y, 0.01)
			s["onde"] = Vector3i(k.global_position)
		if k.global_position.y < -1.0:
			s["caiu"] += 1


func _setup(g: GameManager) -> void:
	g.player.is_player = false # o kart do jogador também vira bot
	var ai := KartAI.new()
	ai.name = "KartAI"
	ai.battle_mode = g.is_battle
	g.player.add_child(ai)
	for k in g.karts:
		var s: Dictionary = {"n": 0, "fora": 0, "alt": 0.0, "onde": Vector3i.ZERO, "caiu": 0, "drift": 0, "parede": 0, "giro": 0, "pulo": 0, "turbo": 0, "batida": 0, "voltas": []}
		_stats[k.name] = s
		k.drift_boost_released.connect(func(_l: int) -> void: s["drift"] += 1)
		k.hit_wall.connect(func(_i: float) -> void: s["parede"] += 1)
		k.spun_out.connect(func() -> void: s["giro"] += 1)
		k.jumped.connect(func() -> void: s["pulo"] += 1)
		k.boosted.connect(func(_p: float) -> void: s["turbo"] += 1)
		k.bumped.connect(func() -> void: s["batida"] += 1)
	if g.lap_manager != null:
		print("SIM pista=%d comprimento=%.0f rampa=%s turbos=%s" % [_index, g.track.path.length, g.track.path.ramps, g.track.path.pads])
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
	var bad: PackedStringArray = []
	if problem != "":
		bad.append(problem)
	if tot["caiu"] > 0:
		bad.append("kart caiu do mapa")
	if _index >= 4:
		for key in _stats:
			if _stats[key]["alt"] > 1.0:
				bad.append("%s subiu em um obstáculo" % key)
	if _index < 4:
		if laps < 16:
			bad.append("nem todos completaram as voltas")
		if tot["pulo"] < 14:
			bad.append("poucos pulos na rampa")
		if tot["drift"] < 8:
			bad.append("bots quase não fazem drift")
		if off > 15.0:
			bad.append("bots saem demais da pista")
	print("SIM pista=%d %s" % [_index, "PASSOU" if bad.is_empty() else "FALHOU: " + ", ".join(bad)])
	get_tree().quit(0 if bad.is_empty() else 1)
