class_name SpectatorHUD
extends CanvasLayer
## Tela de quem ficou do 4º lugar em diante: assiste à corrida secreta ao vivo, com câmera de TV.

var _game: GameManager
var _rows: Array[Label] = []
var _center: Label
var _msg: Label
var _cam_label: Label
var _cam: SpectatorCamera


func bind(g: GameManager) -> void:
	_game = g
	_cam = SpectatorCamera.new()
	_cam.game = g
	g.add_child(_cam)
	g.lap_manager.countdown_tick.connect(_on_countdown)
	g.lap_manager.kart_finished.connect(func(k: KartController, place: int, _t: float) -> void:
		if place == 1:
			_show("%s VENCEU!" % k.shown_name().to_upper(), UIStyle.YELLOW))


func _ready() -> void:
	layer = 10
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 24)
	add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	var card: PanelContainer = UIStyle.card(Color(0.06, 0.04, 0.14, 0.75), Color(0.45, 0.85, 1.0))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(card)
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UIStyle.label("CORRIDA SECRETA", 24, Color(0.6, 0.95, 1.0), 6))
	for i in 3:
		var row: Label = UIStyle.label("", 26, Color.WHITE, 5)
		col.add_child(row)
		_rows.append(row)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var right := VBoxContainer.new()
	top.add_child(right)
	var swap: Button = UIStyle.button("TROCAR CÂMERA", 22, Vector2(240, 58))
	swap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	swap.focus_mode = Control.FOCUS_NONE
	swap.pressed.connect(func() -> void: _cam.next())
	right.add_child(swap)
	_cam_label = UIStyle.label("", 20, Color.WHITE, 5)
	_cam_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_cam_label)
	var quit: Button = UIStyle.button("SAIR", 20, Vector2(240, 48))
	quit.focus_mode = Control.FOCUS_NONE
	quit.pressed.connect(func() -> void:
		if _game.online:
			NetworkManager.leave()
		Global.goto_menu())
	right.add_child(quit)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var mid := VBoxContainer.new()
	cc.add_child(mid)
	_center = UIStyle.label("", 170, UIStyle.YELLOW, 24)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_center)
	_msg = UIStyle.label("", 54, Color.WHITE, 12)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_msg)


func show_waiting() -> void:
	_msg.text = "Esperando os outros jogadores..."


func _on_countdown(value: int) -> void:
	_msg.text = ""
	_center.text = str(value) if value > 0 else "VAI!"
	if value == 0:
		await get_tree().create_timer(0.8).timeout
		_center.text = ""


func _show(text: String, color: Color) -> void:
	_msg.text = text
	_msg.modulate = color


func _process(_delta: float) -> void:
	if _game == null or _game.karts.is_empty():
		return
	var order: Array[KartController] = []
	order.append_array(_game.karts)
	order.sort_custom(func(a: KartController, b: KartController) -> bool: return a.place < b.place)
	for i in _rows.size():
		if i >= order.size():
			break
		var mine: bool = order[i].net_slot == _game.my_cheer
		_rows[i].text = "%dº  %s%s" % [i + 1, order[i].shown_name(), "  (sua torcida)" if mine else ""]
		_rows[i].add_theme_color_override("font_color", UIStyle.YELLOW if mine else Color.WHITE)
	if _cam.target != null:
		_cam_label.text = _cam.target.shown_name()


## Câmera de TV: persegue um kart e, de tempos em tempos, mostra de lado.
class SpectatorCamera extends Camera3D:
	var game: GameManager
	var target: KartController
	var _t: float = 0.0
	var _dir: Vector3 = Vector3.FORWARD
	var _manual: bool = false

	func _ready() -> void:
		far = 900.0
		fov = 66.0
		make_current()
		for k in game.karts:
			if k.net_slot == game.my_cheer:
				target = k
		if target == null and not game.karts.is_empty():
			target = game.karts[0]
		if target != null:
			_dir = -target.global_transform.basis.z
			_place(1.0)

	func next() -> void:
		if game.karts.is_empty():
			return
		_manual = true
		target = game.karts[(game.karts.find(target) + 1) % game.karts.size()]
		_place(1.0)

	func _physics_process(delta: float) -> void:
		if target == null or not is_instance_valid(target):
			return
		_t += delta
		_dir = _dir.slerp(-target.global_transform.basis.z, clampf(delta * 5.0, 0.0, 1.0)).normalized()
		_place(clampf(delta * 7.0, 0.0, 1.0))

	func _place(k: float) -> void:
		var side: float = smoothstep(9.0, 10.5, fmod(_t, 14.0)) - smoothstep(12.5, 14.0, fmod(_t, 14.0)) # vista lateral
		var right: Vector3 = _dir.cross(Vector3.UP)
		var back: Vector3 = -_dir * lerpf(9.5, 3.0, side) + right * side * 7.0 + Vector3(0, lerpf(4.4, 2.2, side), 0)
		global_position = global_position.lerp(target.global_position + back, k)
		look_at(target.global_position + Vector3(0, 1.2, 0) + _dir * lerpf(3.0, 0.5, side), Vector3.UP)
