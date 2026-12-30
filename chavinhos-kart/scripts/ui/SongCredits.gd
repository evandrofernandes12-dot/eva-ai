class_name SongCredits
extends Control
## Nome e autor de cada música do jogo (OPÇÕES > MÚSICAS).


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var card: PanelContainer = UIStyle.card(Color(0.12, 0.07, 0.03, 0.98))
	cc.add_child(card)
	UIStyle.enter(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UIStyle.label("MÚSICAS", 42, UIStyle.YELLOW, 8))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 36)
	grid.add_theme_constant_override("v_separation", 4)
	col.add_child(grid)
	for key: String in AudioManager.SONGS:
		var info: Array = AudioManager.SONGS[key]
		var l: Label = UIStyle.label("%s  ·  %s" % [info[2], info[3]], 20, Color.WHITE, 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(l)
	var back: Button = UIStyle.button("VOLTAR", 28, Vector2(260, 58))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(queue_free)
	col.add_child(back)
	back.grab_focus()
