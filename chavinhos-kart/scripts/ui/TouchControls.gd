class_name TouchControls
extends Control
## Controles de toque (tablet/celular): injeta as mesmas ações do Input Map usadas no teclado.
## Multitoque: cada botão trata o próprio dedo, então dá para virar e acelerar ao mesmo tempo.
## Fica oculto até detectar uma tela de toque (ou o primeiro toque).
##
## Layout personalizável (editor em Opções > Configurar controles): cada botão pode ser arrastado
## e redimensionado; fica salvo em Save "touch_layout" = { id: [centro_x 0..1, centro_y 0..1, escala] }.

signal pause_pressed
signal button_selected(button: TouchButton)

## true = modo editor: os botões são arrastados em vez de apertados.
var edit_mode: bool = false
var selected: TouchButton

var _buttons: Array[TouchButton] = []
var _steer_buttons: Array[TouchButton] = []
var _joystick: Joystick
var _item_button: TouchButton
var _power_button: TouchButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# joystick invisível (aparece onde o dedo tocar) — criado primeiro para ficar por baixo dos botões
	_joystick = Joystick.new()
	_joystick.edit_mode = edit_mode
	add_child(_joystick)
	# ...ou botões de direção (opção "Setas")
	var left_b: TouchButton = _add("", "steer_left", 20, 24, 150, false)
	left_b.arrow = -1
	left_b.display_name = "Seta esquerda"
	var right_b: TouchButton = _add("", "steer_right", 184, 24, 150, false)
	right_b.arrow = 1
	right_b.display_name = "Seta direita"
	_steer_buttons = [left_b, right_b]
	_add("VOLTAR", "reset_kart", 20, 215, 78, false, 15).display_name = "Voltar à pista"
	# direita: pedais e ações
	_add("ACEL", "accelerate", 20, 20, 150, true, 24).display_name = "Acelerador"
	_add("FREIO", "brake", 184, 20, 112, true, 20).display_name = "Freio"
	_add("DRIFT", "drift", 20, 186, 112, true, 20).display_name = "Drift"
	_item_button = _add("ITEM", "use_item", 148, 182, 98, true, 19)
	_item_button.display_name = "Item"
	_power_button = _add("PODER", "use_power", 258, 146, 106, true, 18)
	_power_button.display_name = "Poder"
	var pause: TouchButton = _add("II", "", 0, 0, 62, false, 24)
	pause.display_name = "Pausa"
	pause.from_top = 20.0
	pause.center_x = true
	pause.tapped.connect(func() -> void: pause_pressed.emit())
	get_viewport().size_changed.connect(_layout)
	refresh()


## Reaplica as opções salvas (visibilidade, tipo de direção, tamanho, opacidade e posições).
func refresh() -> void:
	var mode: int = int(Save.get_setting("touch_mode", 0))
	var auto_on: bool = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	visible = edit_mode or (mode == 1) or (mode == 0 and auto_on)
	modulate.a = 1.0 if edit_mode else float(Save.get_setting("touch_alpha", 1.0))
	var joystick_mode: bool = int(Save.get_setting("steer_mode", 0)) == 0
	_joystick.visible = joystick_mode
	_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE if edit_mode else Control.MOUSE_FILTER_STOP
	for b in _steer_buttons:
		b.visible = not joystick_mode
		if joystick_mode:
			b.release()
	if not joystick_mode:
		_joystick.release()
	_layout()


## Mostra no botão ITEM o que está guardado (0 = nada).
func show_item(type: int) -> void:
	if _item_button.item != type:
		_item_button.item = type
		_item_button.queue_redraw()


## Medidor do poder no botão PODER (redesenha só quando muda; cheio, ele respira).
func show_power(kart: KartController) -> void:
	var state: int = 1000 + kart.power_shots if kart.power_ready() else int(kart.power_charge * 100.0)
	if _power_button.power != kart or _power_button.power_state != state or kart.power_ready():
		_power_button.power = kart
		_power_button.power_state = state
		_power_button.queue_redraw()


func power_button() -> TouchButton:
	return _power_button


func _scale() -> float:
	return float(Save.get_setting("touch_scale", 1.0))


## Tamanho base do botão (antes da escala individual escolhida no editor).
func _base_size(b: TouchButton) -> float:
	return b.size_px if b.center_x else b.size_px * _scale()


## Posição padrão (quando o jogador ainda não personalizou).
func _default_rect(b: TouchButton, vs: Vector2) -> Rect2:
	var sc: float = _scale()
	var sz: float = _base_size(b)
	var x: float = vs.x - b.margin - sz if b.right_side else b.margin
	if b.center_x: # pausa: no topo, ao lado direito do ícone do item
		x = vs.x * 0.5 + 75.0
	var y: float = b.from_top if b.from_top >= 0.0 else vs.y - b.bottom * sc - sz
	return Rect2(Vector2(x, y), Vector2(sz, sz))


func _layout_data() -> Dictionary:
	var d: Variant = Save.get_setting("touch_layout", {})
	return (d as Dictionary).duplicate() if d is Dictionary else {}


## Posiciona os botões em coordenadas absolutas da tela (independe do tamanho do pai).
func _layout() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var data: Dictionary = _layout_data()
	for b in _buttons:
		var rect: Rect2 = _default_rect(b, vs)
		if data.has(b.id):
			var e: Array = data[b.id]
			var sz: float = _base_size(b) * (float(e[2]) if e.size() > 2 else 1.0)
			var center := Vector2(float(e[0]) * vs.x, float(e[1]) * vs.y)
			rect = Rect2(center - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
		b.position = rect.position
		b.size = rect.size
		b.highlight = edit_mode and b == selected
		b.queue_redraw()
	# área do joystick: metade esquerda ou direita, abaixo do topo da tela
	var right_side: bool = int(Save.get_setting("joy_side", 0)) == 1
	_joystick.position = Vector2(vs.x * 0.54 if right_side else 0.0, vs.y * 0.3)
	_joystick.size = Vector2(vs.x * 0.46, vs.y * 0.7)
	_joystick.radius = 78.0 * _scale()
	_joystick.hint_right = right_side
	_joystick.queue_redraw()


# ---------------------------------------------------------------- editor

func _on_button_grabbed(b: TouchButton) -> void:
	selected = b
	button_selected.emit(b)
	_layout()


## Salva a posição atual de um botão (chamado ao soltar depois de arrastar).
func _on_button_moved(b: TouchButton) -> void:
	var vs: Vector2 = get_viewport_rect().size
	var data: Dictionary = _layout_data()
	var center: Vector2 = b.position + b.size * 0.5
	center = center.clamp(b.size * 0.5, vs - b.size * 0.5)
	data[b.id] = [center.x / vs.x, center.y / vs.y, b.size.x / _base_size(b)]
	Save.set_setting("touch_layout", data)
	_layout()


## Muda o tamanho do botão selecionado (fator multiplicativo), mantendo o centro.
func resize_selected(factor: float) -> void:
	if selected == null:
		return
	var vs: Vector2 = get_viewport_rect().size
	var data: Dictionary = _layout_data()
	var center: Vector2 = selected.position + selected.size * 0.5
	var scale_now: float = selected.size.x / _base_size(selected)
	var new_scale: float = clampf(scale_now * factor, 0.5, 2.2)
	data[selected.id] = [center.x / vs.x, center.y / vs.y, new_scale]
	Save.set_setting("touch_layout", data)
	_layout()


func selected_scale_percent() -> int:
	if selected == null:
		return 100
	return int(round(selected.size.x / _base_size(selected) * 100.0))


func reset_layout() -> void:
	Save.set_setting("touch_layout", {})
	selected = null
	_layout()


# ---------------------------------------------------------------- jogo

func _input(event: InputEvent) -> void:
	if not visible and event is InputEventScreenTouch and int(Save.get_setting("touch_mode", 0)) != 2:
		visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		for b in _buttons:
			b.release()
		_joystick.release()


func _add(text: String, action: String, margin: float, bottom: float, size_px: float, right_side: bool, font: int = 28) -> TouchButton:
	var b := TouchButton.new()
	b.action = action
	b.id = action if action != "" else "pause"
	b.label_text = text
	b.font_size = font
	b.margin = margin
	b.bottom = bottom
	b.size_px = size_px
	b.right_side = right_side
	b.edit_mode = edit_mode
	b.grabbed.connect(_on_button_grabbed)
	b.moved.connect(_on_button_moved)
	add_child(b)
	_buttons.append(b)
	return b


## Botão redondo que mantém a ação do Input pressionada enquanto o dedo estiver sobre ele.
## No modo editor ele é arrastado em vez de apertado.
class TouchButton extends Control:
	signal tapped
	signal grabbed(button: TouchButton)
	signal moved(button: TouchButton)

	var action: String = ""
	var id: String = ""
	var display_name: String = ""
	var label_text: String = ""
	var font_size: int = 28
	var margin: float = 0.0
	var bottom: float = 0.0
	var size_px: float = 100.0
	var right_side: bool = true
	var from_top: float = -1.0
	var center_x: bool = false
	var item: int = 0 # item guardado (botão ITEM)
	var power: KartController # botão PODER: de quem é o medidor
	var power_state: int = -1
	var arrow: int = 0 # -1 seta para a esquerda, 1 para a direita (desenhada, sem fonte)
	var edit_mode: bool = false
	var highlight: bool = false
	var _touch_index: int = -99
	var _down: bool = false
	var _dragging: bool = false
	var _drag_src: String = "" # "touch" ou "mouse" (o toque também gera mouse emulado)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if edit_mode:
			_edit_input(event)
			return
		if event is InputEventScreenTouch:
			var t: InputEventScreenTouch = event
			if t.pressed and not _down:
				_touch_index = t.index
				_set_down(true)
			elif not t.pressed and t.index == _touch_index:
				_set_down(false)
			accept_event()
		elif event is InputEventMouseButton:
			# mouse (e toque emulado como mouse): só vale se não houver toque nativo ativo
			var m: InputEventMouseButton = event
			if m.button_index == MOUSE_BUTTON_LEFT:
				if m.pressed and not _down:
					_touch_index = -1
					_set_down(true)
				elif not m.pressed and _touch_index == -1:
					_set_down(false)
				accept_event()

	func _edit_input(event: InputEvent) -> void:
		var src: String = ""
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			src = "touch"
		elif event is InputEventMouseButton or event is InputEventMouseMotion:
			src = "mouse"
		else:
			return
		if event is InputEventScreenTouch or (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
			var pressed: bool = event.is_pressed()
			if pressed and not _dragging:
				_dragging = true
				_drag_src = src
				grabbed.emit(self)
			elif not pressed and _dragging and src == _drag_src:
				_dragging = false
				moved.emit(self)
			accept_event()
		elif _dragging and src == _drag_src:
			var rel: Vector2 = Vector2.ZERO
			if event is InputEventScreenDrag:
				rel = (event as InputEventScreenDrag).relative
			elif event is InputEventMouseMotion:
				rel = (event as InputEventMouseMotion).relative
			var vs: Vector2 = get_viewport_rect().size
			position = (position + rel).clamp(Vector2.ZERO, vs - size)
			accept_event()

	func _set_down(v: bool) -> void:
		if _down == v:
			return
		_down = v
		if action != "":
			if v:
				Input.action_press(action, 1.0)
			else:
				Input.action_release(action)
		elif v:
			tapped.emit()
		queue_redraw()

	func release() -> void:
		_set_down(false)
		_dragging = false

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if power != null and is_instance_valid(power) and not edit_mode:
			PowerBadge.paint(self, c, minf(size.x, size.y) * 0.5, power, _down)
			return
		var lit: bool = _down or highlight
		var col: Color = Color(1.0, 0.85, 0.3, 0.7) if lit else Color(0.1, 0.06, 0.02, 0.45)
		draw_circle(c, minf(size.x, size.y) * 0.5, col)
		draw_arc(c, minf(size.x, size.y) * 0.5 - 2.0, 0.0, TAU, 48, Color(1, 1, 1, 0.8), 4.0, true)
		if highlight: # selecionado no editor
			draw_arc(c, minf(size.x, size.y) * 0.5 + 5.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.2), 5.0, true)
		if arrow != 0:
			var r: float = minf(size.x, size.y) * 0.22
			var tip := Vector2(c.x + r * float(arrow), c.y)
			var back_x: float = c.x - r * 0.8 * float(arrow)
			var col_a: Color = Color.WHITE if not lit else Color(0.2, 0.1, 0.0)
			draw_colored_polygon(PackedVector2Array([tip, Vector2(back_x, c.y - r), Vector2(back_x, c.y + r)]), col_a)
			return
		if item != 0 and not edit_mode: # tem item: o botão acende e mostra qual é
			var full: float = minf(size.x, size.y) * 0.5
			draw_circle(c, full - 4.0, (ItemDefs.COLORS.get(item, Color.WHITE) as Color).darkened(0.25))
			draw_arc(c, full - 3.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.25), 7.0, true)
			var pic: float = full * 1.35
			draw_texture_rect(ItemDefs.icon(item), Rect2(c - Vector2(pic, pic) * 0.5, Vector2(pic, pic)), false)
			return
		var font: Font = ThemeDB.fallback_font
		var fs: int = int(float(font_size) * clampf(size.x / maxf(size_px, 1.0), 0.7, 1.8))
		var ts: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, Vector2(c.x - ts.x * 0.5, c.y + ts.y * 0.3), label_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if not lit else Color(0.2, 0.1, 0.0))


## Joystick flutuante: invisível até tocar; nasce onde o dedo encostou e vira o kart conforme o
## arraste para os lados (analógico: quanto mais longe, mais vira).
class Joystick extends Control:
	var radius: float = 78.0
	var edit_mode: bool = false
	var hint_right: bool = false
	var _touch: int = -99
	var _center: Vector2 = Vector2.ZERO
	var _knob: Vector2 = Vector2.ZERO
	var _active: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var t: InputEventScreenTouch = event
			if t.pressed and not _active:
				_begin(t.index, t.position)
			elif not t.pressed and t.index == _touch:
				release()
			accept_event()
		elif event is InputEventScreenDrag:
			var d: InputEventScreenDrag = event
			if _active and d.index == _touch:
				_move(d.position)
			accept_event()
		elif event is InputEventMouseButton:
			# mouse / toque emulado como mouse (só se nenhum dedo já controla o joystick)
			var m: InputEventMouseButton = event
			if m.button_index == MOUSE_BUTTON_LEFT:
				if m.pressed and not _active:
					_begin(-1, m.position)
				elif not m.pressed and _touch == -1:
					release()
				accept_event()
		elif event is InputEventMouseMotion and _active and _touch == -1:
			_move((event as InputEventMouseMotion).position)

	func _begin(index: int, pos: Vector2) -> void:
		_touch = index
		_active = true
		_center = pos
		_knob = pos
		_apply()
		queue_redraw()

	func _move(pos: Vector2) -> void:
		var off: Vector2 = pos - _center
		if off.length() > radius * 1.6: # o centro acompanha o dedo se ele for longe demais
			_center = pos - off.normalized() * radius * 1.6
			off = pos - _center
		if off.length() > radius:
			off = off.normalized() * radius
		_knob = _center + off
		_apply()
		queue_redraw()

	func release() -> void:
		_active = false
		_touch = -99
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		queue_redraw()

	func _apply() -> void:
		var x: float = clampf((_knob.x - _center.x) / (radius * 0.8), -1.0, 1.0)
		if absf(x) < 0.12: # zona morta
			x = 0.0
		if x > 0.0:
			Input.action_press("steer_right", x)
			Input.action_release("steer_left")
		elif x < 0.0:
			Input.action_press("steer_left", -x)
			Input.action_release("steer_right")
		else:
			Input.action_release("steer_left")
			Input.action_release("steer_right")

	func _draw() -> void:
		if edit_mode: # no editor: mostra a área onde o joystick aparece
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.85, 0.3, 0.12))
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.85, 0.3, 0.6), false, 3.0)
			var font: Font = ThemeDB.fallback_font
			var msg: String = "Área do joystick"
			var ts: Vector2 = font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
			draw_string(font, Vector2((size.x - ts.x) * 0.5, size.y * 0.45), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.9))
		if not _active:
			# dica bem discreta de onde tocar
			var hint := Vector2(size.x - radius - 30.0 if hint_right else radius + 30.0, size.y - radius - 30.0)
			draw_arc(hint, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 3.0, true)
			_arrows(hint, Color(1, 1, 1, 0.22))
			return
		draw_circle(_center, radius, Color(0.08, 0.05, 0.02, 0.35))
		draw_arc(_center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.75), 4.0, true)
		_arrows(_center, Color(1, 1, 1, 0.6))
		draw_circle(_knob, radius * 0.42, Color(1.0, 0.85, 0.3, 0.85))
		draw_arc(_knob, radius * 0.42, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 3.0, true)

	func _arrows(c: Vector2, col: Color) -> void:
		var r: float = radius * 0.16
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(c.x + side * radius * 0.82, c.y)
			var back: float = tip.x - side * r * 1.4
			draw_colored_polygon(PackedVector2Array([tip, Vector2(back, c.y - r), Vector2(back, c.y + r)]), col)
