class_name CupSetup
extends Control
## Monte sua Copa: toque em 4 pistas, na ordem em que quer correr. Tocar de novo tira a pista.

var _picked: Array[int] = []
var _buttons: Array[Button] = []
var _slots: Array[Label] = []
var _preview: PathPreview
var _desc_label: Label
var _hint: Label
var _go_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UIStyle.gradient_bg(Color(0.3, 0.5, 0.8), Color(0.95, 0.7, 0.4)))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "bottom", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	root.add_child(UIStyle.label("MONTE SUA COPA", 52, UIStyle.YELLOW, 12))
	_hint = UIStyle.label("", 24, Color.WHITE, 5)
	root.add_child(_hint)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 30)
	root.add_child(row)
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 10)
	list.add_theme_constant_override("v_separation", 10)
	row.add_child(list)
	for i in TrackCatalog.count():
		var b: Button = UIStyle.button("", 19, Vector2(290, 92))
		b.pressed.connect(_toggle.bind(i))
		list.add_child(b)
		_buttons.append(b)

	var card: PanelContainer = UIStyle.card()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	_preview = PathPreview.new()
	_preview.custom_minimum_size = Vector2(400, 130)
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_preview)
	_desc_label = UIStyle.label("", 18, Color(1, 1, 0.9), 4)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.custom_minimum_size = Vector2(400, 54)
	col.add_child(_desc_label)
	for i in Global.CUP_LENGTH:
		var l: Label = UIStyle.label("", 26, Color.WHITE, 5)
		col.add_child(l)
		_slots.append(l)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	root.add_child(bottom)
	var back: Button = UIStyle.button("VOLTAR", 24, Vector2(200, 60))
	back.pressed.connect(Global.goto_select)
	bottom.add_child(back)
	var luck: Button = UIStyle.button("SORTEAR", 24, Vector2(200, 60))
	luck.pressed.connect(_shuffle)
	bottom.add_child(luck)
	_go_btn = UIStyle.button("COMEÇAR A COPA!", 28, Vector2(380, 60))
	_go_btn.pressed.connect(func() -> void: Global.start_cup(_picked))
	bottom.add_child(_go_btn)

	_show_track(0)
	_refresh()
	_buttons[0].grab_focus()


func _toggle(i: int) -> void:
	if _picked.has(i):
		_picked.erase(i)
	elif _picked.size() < Global.CUP_LENGTH:
		_picked.append(i)
	_show_track(i)
	_refresh()


func _shuffle() -> void:
	var all: Array = range(TrackCatalog.count())
	all.shuffle()
	_picked.assign(all.slice(0, Global.CUP_LENGTH))
	_show_track(_picked[0])
	_refresh()


func _show_track(i: int) -> void:
	_preview.set_points(TrackCatalog.preview_points(i), TrackCatalog.photo(i))
	_desc_label.text = "%s: %s" % [TrackCatalog.track_name(i), str(TrackCatalog.info(i)["desc"])]


func _refresh() -> void:
	var left: int = Global.CUP_LENGTH - _picked.size()
	_hint.text = "Tudo pronto! Para trocar, toque em uma pista escolhida e ela sai." if left == 0 \
		else "Toque nas pistas na ordem em que quer correr. Falta%s %d." % ["" if left == 1 else "m", left]
	for i in _buttons.size():
		var at: int = _picked.find(i)
		_buttons[i].text = TrackCatalog.track_name(i) if at < 0 else "%dª - %s" % [at + 1, TrackCatalog.track_name(i)]
		_buttons[i].self_modulate = Color.WHITE if at < 0 else Color(0.55, 1.0, 0.55)
	for i in _slots.size():
		var filled: bool = i < _picked.size()
		_slots[i].text = "%dª corrida: %s" % [i + 1, TrackCatalog.track_name(_picked[i]) if filled else "..."]
		_slots[i].modulate = Color.WHITE if filled else Color(1, 1, 1, 0.5)
	_go_btn.disabled = left > 0
	_go_btn.modulate.a = 0.45 if left > 0 else 1.0
