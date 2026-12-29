class_name Lobby
extends Control
## Sala online: lista de jogadores, escolha de piloto e (anfitrião) modo/pista/voltas + iniciar.

var _players_box: VBoxContainer
var _preview: KartPreview
var _racer_opt: OptionButton
var _power_label: Label
var _vote_opt: OptionButton # no servidor, cada um vota na pista
var _votes_label: Label
var _mode_opt: OptionButton
var _track_opt: OptionButton
var _laps_opt: OptionButton
var _start_btn: Button
var _ready_btn: Button
var _info: Label
var _updating: bool = false


func _ready() -> void:
	var preview_only: bool = "--ver-sala" in OS.get_cmdline_user_args() # conferir a tela sem servidor
	if preview_only:
		NetworkManager.players = {
			2: {"name": "Ana", "racer": "rexton", "ready": true, "vote": 4},
			3: {"name": "Bia", "racer": "brunhild", "ready": true, "vote": 4},
			4: {"name": "Caio", "racer": "runa", "ready": false, "vote": 1},
		}
	if not NetworkManager.active and not preview_only:
		Global.goto_online()
		return
	if NetworkManager.dedicated:
		return # o servidor não tem tela
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UIStyle.gradient_bg(Color(0.25, 0.45, 0.8), Color(0.12, 0.15, 0.35)))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "bottom", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	root.add_child(UIStyle.label("SALA: %s" % NetworkManager.room_name, 46, UIStyle.YELLOW, 10))
	_info = UIStyle.label("", 18, Color(0.85, 0.95, 1.0), 3)
	root.add_child(_info)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(row)

	# ---- jogadores
	var pcard: PanelContainer = UIStyle.card()
	pcard.custom_minimum_size = Vector2(430, 0)
	row.add_child(pcard)
	var pcol := VBoxContainer.new()
	pcard.add_child(pcol)
	pcol.add_child(UIStyle.label("Jogadores", 28, Color.WHITE, 6))
	_players_box = VBoxContainer.new()
	_players_box.add_theme_constant_override("separation", 6)
	pcol.add_child(_players_box)

	# ---- meu piloto + prévia
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)
	_preview = KartPreview.new()
	_preview.custom_minimum_size = Vector2(380, 240)
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(_preview)
	_racer_opt = OptionButton.new()
	_racer_opt.custom_minimum_size = Vector2(360, 52)
	_racer_opt.add_theme_font_size_override("font_size", 22)
	for r in Global.racers:
		_racer_opt.add_item(r.display_name)
	var my: String = Global.selected_racer.id if Global.selected_racer != null else Global.racers[0].id
	for i in Global.racers.size():
		if Global.racers[i].id == my:
			_racer_opt.select(i)
	_racer_opt.item_selected.connect(_on_racer)
	mid.add_child(UIStyle.label("Seu piloto", 22, Color.WHITE, 4))
	mid.add_child(_racer_opt)
	_power_label = UIStyle.label("", 18, Color.WHITE, 4)
	_power_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_power_label.custom_minimum_size = Vector2(360, 0)
	mid.add_child(_power_label)

	# ---- configurações da corrida
	var scard: PanelContainer = UIStyle.card()
	row.add_child(scard)
	var scol := VBoxContainer.new()
	scol.add_theme_constant_override("separation", 8)
	scard.add_child(scol)
	scol.add_child(UIStyle.label("Corrida", 28, Color.WHITE, 6))
	_mode_opt = _option(scol, "Modo", ["Corrida", "Batalha de Balões"])
	(_mode_opt.get_parent() as Control).visible = false # batalha ainda é só offline
	var tracks: Array[String] = []
	for i in TrackCatalog.count():
		tracks.append(TrackCatalog.track_name(i))
	_track_opt = _option(scol, "Pista", tracks)
	var choices: Array[String] = ["Surpresa (sorteio)"]
	choices.append_array(tracks)
	_vote_opt = _option(scol, "Pista", choices)
	_vote_opt.item_selected.connect(func(i: int) -> void: NetworkManager.set_vote(i - 1))
	_votes_label = UIStyle.label("", 20, Color(0.7, 0.95, 1.0), 4)
	_votes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_votes_label.custom_minimum_size = Vector2(400, 0)
	scol.add_child(_votes_label)
	_laps_opt = _option(scol, "Voltas", ["3", "5", "7"])
	var editable: bool = NetworkManager.is_host and not NetworkManager.dedicated
	for o in [_mode_opt, _track_opt, _laps_opt]:
		(o as OptionButton).disabled = not editable
		(o as OptionButton).item_selected.connect(_on_settings_changed)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	root.add_child(bottom)
	var leave: Button = UIStyle.button("SAIR DA SALA", 24, Vector2(260, 58))
	leave.pressed.connect(_leave)
	bottom.add_child(leave)
	_start_btn = UIStyle.button("INICIAR CORRIDA", 28, Vector2(340, 58))
	_start_btn.pressed.connect(NetworkManager.start_race)
	bottom.add_child(_start_btn)
	_ready_btn = UIStyle.button("PRONTO", 28, Vector2(260, 58))
	_ready_btn.toggle_mode = true
	_ready_btn.toggled.connect(func(on: bool) -> void: NetworkManager.set_ready(on))
	bottom.add_child(_ready_btn)
	_start_btn.visible = NetworkManager.is_host and not NetworkManager.dedicated
	_ready_btn.visible = NetworkManager.dedicated or not NetworkManager.is_host

	NetworkManager.lobby_updated.connect(_refresh)
	NetworkManager.disconnected_from_host.connect(_on_host_gone)
	_on_racer(_racer_opt.selected)
	_refresh()
	_start_btn.grab_focus()


func _exit_tree() -> void:
	if NetworkManager.lobby_updated.is_connected(_refresh):
		NetworkManager.lobby_updated.disconnect(_refresh)
	if NetworkManager.disconnected_from_host.is_connected(_on_host_gone):
		NetworkManager.disconnected_from_host.disconnect(_on_host_gone)


func _option(parent: Control, label: String, items: Array[String]) -> OptionButton:
	var r := HBoxContainer.new()
	var l: Label = UIStyle.label(label, 22, Color.WHITE, 4)
	l.custom_minimum_size = Vector2(110, 0)
	r.add_child(l)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(300, 50)
	o.add_theme_font_size_override("font_size", 20)
	for it in items:
		o.add_item(it)
	o.get_popup().add_theme_font_size_override("font_size", 26) # fácil de tocar
	o.get_popup().add_theme_constant_override("v_separation", 16)
	r.add_child(o)
	parent.add_child(r)
	return o


func _on_racer(i: int) -> void:
	var stats: RacerStats = Global.racers[i]
	Global.select_racer(stats)
	_preview.set_racer(stats)
	_power_label.text = "Poder: %s. %s" % [PowerDefs.title(stats.id), PowerDefs.about(stats.id)]
	_power_label.add_theme_color_override("font_color", PowerDefs.color(stats.id).lightened(0.3))
	NetworkManager.set_my_racer(stats.id)


func _on_settings_changed(_i: int) -> void:
	if _updating:
		return
	NetworkManager.set_settings({
		"battle": false,
		"track": _track_opt.selected,
		"laps": int(_laps_opt.get_item_text(_laps_opt.selected)),
	})


func _refresh() -> void:
	for c in _players_box.get_children():
		c.queue_free()
	for id in NetworkManager.players:
		var p: Dictionary = NetworkManager.players[id]
		var racer: RacerStats = Global.get_racer(str(p["racer"]))
		var tag: String = " (anfitrião)" if int(id) == 1 else ""
		var ready_mark: String = "  [PRONTO]" if bool(p["ready"]) and (NetworkManager.dedicated or int(id) != 1) else ""
		var me: bool = int(id) == NetworkManager.my_id()
		var pts: int = int(p.get("pts", 0))
		var score: String = "  (%d pts)" % pts if pts > 0 else ""
		_players_box.add_child(UIStyle.label("%s - %s%s%s%s" % [str(p["name"]), racer.display_name, tag, score, ready_mark],
			22, UIStyle.YELLOW if me else Color.WHITE, 4))
	if NetworkManager.players.is_empty():
		_players_box.add_child(UIStyle.label("Aguardando jogadores...", 20, Color(0.8, 0.8, 0.8), 3))
	var s: Dictionary = NetworkManager.settings
	_updating = true
	_mode_opt.select(0)
	_track_opt.select(clampi(int(s["track"]), 0, TrackCatalog.count() - 1))
	for i in _laps_opt.item_count:
		if int(_laps_opt.get_item_text(i)) == int(s["laps"]):
			_laps_opt.select(i)
	_updating = false
	_refresh_votes()
	if NetworkManager.players.has(NetworkManager.my_id()):
		_ready_btn.set_pressed_no_signal(bool(NetworkManager.players[NetworkManager.my_id()]["ready"]))
	_track_opt.disabled = (not NetworkManager.is_host) or NetworkManager.dedicated
	_laps_opt.disabled = _track_opt.disabled
	var ips: PackedStringArray = NetworkManager.local_addresses()
	if NetworkManager.is_host:
		_info.text = "Amigos na mesma rede veem a sala sozinhos. Endereço: %s  (porta %d)" % [", ".join(ips) if not ips.is_empty() else "?", NetworkManager.PORT]
	else:
		_info.text = _status_text()
	if _start_btn.visible:
		_start_btn.disabled = false


func _refresh_votes() -> void:
	var on_server: bool = not NetworkManager.is_host and not NetworkManager.players.has(1)
	(_vote_opt.get_parent() as Control).visible = on_server
	_votes_label.visible = on_server
	(_track_opt.get_parent() as Control).visible = not on_server
	(_laps_opt.get_parent() as Control).visible = not on_server
	if not on_server:
		return
	var me: Dictionary = NetworkManager.players.get(NetworkManager.my_id(), {})
	_vote_opt.select(int(me.get("vote", -1)) + 1)
	var lines: PackedStringArray = ["Escolha a pista: a mais votada ganha."]
	var votes: Dictionary = NetworkManager.track_votes()
	for i in TrackCatalog.count():
		if votes.has(i):
			lines.append("%s: %d voto%s" % [TrackCatalog.track_name(i), votes[i], "" if votes[i] == 1 else "s"])
	_votes_label.text = "\n".join(lines)


func _status_text() -> String:
	if NetworkManager.racing:
		return "Corrida em andamento. Marque PRONTO para entrar na próxima."
	if NetworkManager.start_in >= 0.0:
		return "Largada em %d s, com quem marcou PRONTO." % ceili(NetworkManager.start_in)
	return "Marque PRONTO quando quiser começar."


func _process(_delta: float) -> void:
	if _info != null and NetworkManager.active and not NetworkManager.is_host:
		_info.text = _status_text()


func _leave() -> void:
	NetworkManager.leave()
	Global.goto_online()


func _on_host_gone() -> void:
	Global.goto_online()
