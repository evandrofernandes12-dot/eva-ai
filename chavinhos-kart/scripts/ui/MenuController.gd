class_name MenuController
extends Control
## Menu principal (com o cenário vivo do MenuWorld atrás): modos de jogo (Corrida, Copa, Batalha, Desafios, Online), opções e controles.

var _controls_panel: Control


func _ready() -> void:
	if NetworkManager.is_headless():
		return # servidor: não monta o menu
	AudioManager.play_music("menu")
	AudioManager.fetch_music("escolha")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var world := MenuWorld.new()
	add_child(world)
	var cover: TextureRect = UIStyle.gradient_bg(Color(0.98, 0.72, 0.35), Color(0.5, 0.25, 0.14))
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	world.ready_to_show.connect(func() -> void: # o cenário monta por trás e aparece pronto
		var tw: Tween = cover.create_tween()
		tw.tween_property(cover, "modulate:a", 0.0, 0.6)
		tw.tween_callback(cover.queue_free))
	add_child(UIStyle.side_shade())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	margin.add_theme_constant_override("margin_right", 40)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)

	# logo grande à direita, em cima do piloto
	var title := TextureRect.new()
	title.texture = load("res://assets/logo/logo.png")
	title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.anchor_right = 1.0
	title.offset_left = 620.0
	title.offset_top = 6.0
	title.offset_right = -20.0
	title.offset_bottom = 316.0
	add_child(title)
	box.add_child(UIStyle.label("Uma corrida maluca pela Fenda do Tempo!", 26, Color.WHITE, 7))
	box.add_child(UIStyle.label("Ouro %d  ·  Prata %d  ·  Bronze %d  ·  Desafios %d/%d" % [
		Save.trophy_count("gold"), Save.trophy_count("silver"), Save.trophy_count("bronze"),
		Save.challenges_done_count(), ChallengeDefs.LIST.size()], 18, Color(1, 1, 0.85), 4))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(gap)

	var first: Button = _mode_button(box, "CORRIDA RÁPIDA", _go_mode.bind(Global.Mode.QUICK))
	_mode_button(box, "COPA (escolha 4 pistas)", _go_mode.bind(Global.Mode.CUP))
	_mode_button(box, "BATALHA DE BALÕES", _go_mode.bind(Global.Mode.BATTLE))
	_mode_button(box, "DESAFIOS", _go_mode.bind(Global.Mode.CHALLENGE))
	_mode_button(box, "JOGAR ONLINE", Global.goto_online)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var cups: Button = UIStyle.button("TROFÉUS", 22, Vector2(140, 54))
	cups.pressed.connect(func() -> void: add_child(TrophyRoom.new()))
	row.add_child(cups)
	var opt: Button = UIStyle.button("OPÇÕES", 22, Vector2(130, 54))
	opt.pressed.connect(_open_options)
	row.add_child(opt)
	var ctl: Button = UIStyle.button("CONTROLES", 22, Vector2(160, 54))
	ctl.pressed.connect(_toggle_controls)
	row.add_child(ctl)
	var quit: Button = UIStyle.button("SAIR", 22, Vector2(84, 54))
	quit.pressed.connect(_quit)
	row.add_child(quit)

	var ver: Label = UIStyle.label("v%s" % NetworkManager.GAME_VERSION, 16, Color(1, 1, 1, 0.85), 3)
	ver.anchor_left = 1.0
	ver.anchor_top = 1.0
	ver.anchor_right = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -120.0
	ver.offset_top = -34.0
	ver.offset_right = -12.0
	ver.offset_bottom = -8.0
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ver)
	_build_controls_panel()
	first.grab_focus()
	for i in box.get_child_count(): # entram em sequência
		UIStyle.enter(box.get_child(i) as Control, 0.04 * float(i))
	await get_tree().process_frame
	if not UIStyle.calm():
		UIStyle.pulse(title, 0.025, 2.2)


func _mode_button(parent: Control, text: String, action: Callable) -> Button:
	var b: Button = UIStyle.button(text, 28, Vector2(540, 64))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _go_mode(mode: int) -> void:
	Global.mode = mode
	if mode == Global.Mode.CHALLENGE:
		Global.goto_challenges()
	else:
		Global.goto_select()


func _open_options() -> void:
	add_child(OptionsPanel.new())


## No navegador o jogo não consegue fechar a aba (desligar só congelaria a tela): tenta e, se não der, explica.
func _quit() -> void:
	if not NetworkManager.is_web():
		get_tree().quit()
		return
	JavaScriptBridge.eval("window.close()")
	var screen := ColorRect.new()
	screen.color = Color(0.12, 0.07, 0.03, 1.0)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	cc.add_child(col)
	for line: Array in [["OBRIGADO POR JOGAR!", 56, UIStyle.YELLOW], ["Para sair, feche esta aba do navegador.", 28, Color.WHITE]]:
		var l: Label = UIStyle.label(str(line[0]), int(line[1]), line[2] as Color, 8)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	var back: Button = UIStyle.button("VOLTAR AO JOGO")
	back.pressed.connect(screen.queue_free)
	col.add_child(back)
	back.grab_focus()


func _build_controls_panel() -> void:
	_controls_panel = Control.new()
	_controls_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_panel.visible = false
	add_child(_controls_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_panel.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_panel.add_child(cc)
	var panel: PanelContainer = UIStyle.card(Color(0.12, 0.07, 0.03, 0.97))
	cc.add_child(panel)
	_controls_panel.visibility_changed.connect(func() -> void:
		if _controls_panel.visible:
			UIStyle.enter(panel))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	col.add_child(UIStyle.label("CONTROLES", 44, UIStyle.YELLOW, 8))
	var lines: Array[String] = [
		"TECLADO:  W ou seta cima acelerar  ·  S ou seta baixo frear  ·  A D ou setas virar",
		"Espaço/Shift: drift (segure na curva, solte p/ mini-turbo)",
		"E/Enter: usar item  ·  Q: poder do piloto  ·  R: voltar à pista  ·  Esc: pausa",
		"",
		"TOQUE (tablet/celular): botões na tela",
		"Direção: toque e arraste na metade esquerda (joystick)",
		"ACEL / FREIO  ·  DRIFT  ·  ITEM  ·  PODER  ·  VOLTAR  ·  II pausa",
		"Mude a posição, o tamanho e o tipo em OPÇÕES > Configurar controles.",
	]
	for line in lines:
		col.add_child(UIStyle.label(line, 22, Color.WHITE, 4))
	var back: Button = UIStyle.button("VOLTAR", 28, Vector2(240, 56))
	back.pressed.connect(_toggle_controls)
	col.add_child(back)


func _toggle_controls() -> void:
	_controls_panel.visible = not _controls_panel.visible
	if _controls_panel.visible:
		for b in _controls_panel.find_children("*", "Button", true, false):
			(b as Button).grab_focus()
			break
