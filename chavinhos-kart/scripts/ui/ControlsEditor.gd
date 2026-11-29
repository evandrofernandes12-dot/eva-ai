class_name ControlsEditor
extends Control
## Editor dos controles de toque: arraste os botões, mude o tamanho de cada um, escolha joystick ou
## setas e o lado do joystick. Tudo é salvo na hora (Save) e vale para o jogo.

signal closed

var _tc: TouchControls
var _sel_label: Label
var _steer_opt: OptionButton
var _side_opt: OptionButton
var _panel: PanelContainer
var _hidden: Array[TouchControls] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# esconde os botões do jogo que ficam atrás (para não aparecerem dois conjuntos)
	for n in get_parent().get_children():
		if n is TouchControls:
			(n as TouchControls).visible = false
			_hidden.append(n as TouchControls)
	_tc = TouchControls.new()
	_tc.edit_mode = true
	add_child(_tc)
	_tc.button_selected.connect(_on_selected)

	# painel de ajustes (canto superior esquerdo; dá para recolher)
	_panel = UIStyle.card(Color(0.1, 0.06, 0.02, 0.94))
	_panel.position = Vector2(16, 16)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	col.add_child(UIStyle.label("CONFIGURAR CONTROLES", 26, UIStyle.YELLOW, 6))
	col.add_child(UIStyle.label("Arraste os botões para onde preferir.\nToque num botão para mudar o tamanho dele.", 16, Color(1, 1, 0.9), 3))

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	col.add_child(row1)
	row1.add_child(UIStyle.label("Direção:", 18, Color.WHITE, 3))
	_steer_opt = OptionButton.new()
	_steer_opt.add_item("Joystick", 0)
	_steer_opt.add_item("Setas", 1)
	_steer_opt.custom_minimum_size = Vector2(150, 44)
	_steer_opt.select(int(Save.get_setting("steer_mode", 0)))
	_steer_opt.item_selected.connect(func(i: int) -> void:
		Save.set_setting("steer_mode", i)
		_update_side_visibility()
		_tc.refresh())
	row1.add_child(_steer_opt)
	_side_opt = OptionButton.new()
	_side_opt.add_item("Joystick à esquerda", 0)
	_side_opt.add_item("Joystick à direita", 1)
	_side_opt.custom_minimum_size = Vector2(210, 44)
	_side_opt.select(int(Save.get_setting("joy_side", 0)))
	_side_opt.item_selected.connect(func(i: int) -> void:
		Save.set_setting("joy_side", i)
		_tc.refresh())
	row1.add_child(_side_opt)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	col.add_child(row2)
	_sel_label = UIStyle.label("Nenhum botão selecionado", 18, Color.WHITE, 3)
	_sel_label.custom_minimum_size = Vector2(230, 0)
	row2.add_child(_sel_label)
	var minus: Button = UIStyle.button("−", 26, Vector2(56, 48))
	minus.pressed.connect(func() -> void: _resize(1.0 / 1.12))
	row2.add_child(minus)
	var plus: Button = UIStyle.button("+", 26, Vector2(56, 48))
	plus.pressed.connect(func() -> void: _resize(1.12))
	row2.add_child(plus)

	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	col.add_child(row3)
	var reset: Button = UIStyle.button("PADRÃO", 20, Vector2(140, 50))
	reset.pressed.connect(_reset)
	row3.add_child(reset)
	var hide_btn: Button = UIStyle.button("ESCONDER PAINEL", 18, Vector2(190, 50))
	hide_btn.pressed.connect(_toggle_panel)
	row3.add_child(hide_btn)
	var done: Button = UIStyle.button("PRONTO", 22, Vector2(140, 50))
	done.pressed.connect(_close)
	row3.add_child(done)

	# botão pequeno para reabrir o painel quando estiver escondido
	var show_btn: Button = UIStyle.button("AJUSTES", 18, Vector2(120, 46))
	show_btn.name = "ShowPanel"
	show_btn.position = Vector2(16, 16)
	show_btn.visible = false
	show_btn.pressed.connect(_toggle_panel)
	add_child(show_btn)

	_update_side_visibility()


func _update_side_visibility() -> void:
	_side_opt.visible = _steer_opt.selected == 0


func _on_selected(b: TouchControls.TouchButton) -> void:
	_sel_label.text = "%s: %d%%" % [b.display_name, _tc.selected_scale_percent()]


func _resize(factor: float) -> void:
	_tc.resize_selected(factor)
	if _tc.selected != null:
		_on_selected(_tc.selected)


func _reset() -> void:
	Save.set_setting("steer_mode", 0)
	Save.set_setting("joy_side", 0)
	_steer_opt.select(0)
	_side_opt.select(0)
	_update_side_visibility()
	_tc.reset_layout()
	_tc.refresh()
	_sel_label.text = "Nenhum botão selecionado"


func _toggle_panel() -> void:
	_panel.visible = not _panel.visible
	(get_node("ShowPanel") as Button).visible = not _panel.visible


func _close() -> void:
	for t in _hidden:
		if is_instance_valid(t):
			t.refresh()
	closed.emit()
	queue_free()
