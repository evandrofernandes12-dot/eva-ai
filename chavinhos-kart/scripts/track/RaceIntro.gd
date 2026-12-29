class_name RaceIntro
extends Node3D
## Apresentação antes da largada: passeio pela pista com o nome dela, depois o grid com os pilotos.
## Um toque (ou qualquer botão) pula. No online é curta, para ninguém ficar esperando.

signal finished

const FLY_TIME: float = 3.0
const RAMP_TIME: float = 2.2
const GRID_TIME: float = 3.2

var _track: TrackBase
var _karts: Array[KartController] = []
var _shots: Array[Dictionary] = [] # { time, move: Callable(k de 0 a 1) }
var _shot: int = 0
var _t: float = 0.0
var _age: float = 0.0
var _done: bool = false
var _cam: Camera3D
var _back: Camera3D           # câmera do jogador, devolvida no fim
var _tags: Array[Label3D] = []
var _layer: CanvasLayer
var _top: ColorRect
var _bottom: ColorRect
var _veil: ColorRect


func play(track: TrackBase, karts: Array[KartController], battle: bool, short: bool, title: String, lines: PackedStringArray) -> void:
	_track = track
	_karts = karts
	_back = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 62.0
	if _back != null:
		_cam.far = _back.far
		_cam.near = _back.near
	add_child(_cam)
	if battle:
		_shots.append({"time": FLY_TIME + 1.0, "move": _arena})
	else:
		if not short:
			_shots.append({"time": FLY_TIME, "move": _fly})
			if not track.path.ramps.is_empty():
				_shots.append({"time": RAMP_TIME, "move": _ramp})
		_shots.append({"time": GRID_TIME, "move": _grid})
	_build_tags()
	_build_ui(title, lines)
	(_shots[0]["move"] as Callable).call(0.0)
	_cam.make_current()


# ===================================================================== tomadas

## Ponto da pista a `d` metros da largada, `lat` para o lado e `up` acima do piso.
func _at(d: float, lat: float, up: float) -> Vector3:
	var p: TrackPath = _track.path
	return p.point_at(d) + p.right_at(d) * lat + Vector3.UP * (up + p.surface_y(d))


func _look(from: Vector3, to: Vector3) -> void:
	_cam.global_position = from
	if from.distance_to(to) > 0.1:
		_cam.look_at(to, Vector3.UP)


## Do alto, por cima do trecho do tobogã.
func _fly(k: float) -> void:
	var p: TrackPath = _track.path
	var base: float = p.slide if p.slide >= 0.0 else p.length * 0.45
	var d: float = base - 62.0 + 44.0 * k
	var up: float = lerpf(17.0, 10.0, k)
	_look(p.point_at(d) + p.right_at(d) * lerpf(-5.0, 2.0, k) + Vector3.UP * up, _at(d + 42.0, 0.0, 1.0))


## Rente ao chão, chegando na primeira rampa.
func _ramp(k: float) -> void:
	var d: float = _track.path.ramps[0] - 58.0 + 46.0 * k
	_look(_at(d, lerpf(3.0, 0.0, k), 2.6), _at(d + 22.0, 0.0, 2.2))


## De frente para o grid, do primeiro ao último.
func _grid(k: float) -> void:
	var last: float = 0.0
	var first: float = -999.0
	for kart in _karts:
		var gap: float = _track.path.signed_delta(0.0, kart.path_dist)
		last = minf(last, gap)
		first = maxf(first, gap)
	var s: float = smoothstep(0.0, 1.0, k)
	var d: float = lerpf(first + 9.0, last + 7.0, s)
	var side: float = minf(_track.path.half_width - 1.0, 7.8)
	_look(_at(d, lerpf(side, side * 0.92, s), lerpf(2.2, 2.8, s)), _at(d - 8.0, lerpf(-1.5, -0.5, s), 1.2))


## Batalha: do meio da arena, girando de frente para os pilotos.
func _arena(k: float) -> void:
	var a: float = -0.6 + 2.6 * k
	var out := Vector3(cos(a), 0.0, sin(a))
	_look(out * 37.0 + Vector3.UP * lerpf(7.0, 3.0, k), out.rotated(Vector3.UP, -0.12) * 52.0 + Vector3.UP * 1.4)


# ===================================================================== letreiros

func _build_tags() -> void:
	for kart in _karts:
		var l := Label3D.new()
		l.text = kart.shown_name()
		l.font_size = 72
		l.outline_size = 24
		l.pixel_size = 0.0062
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = UIStyle.YELLOW if kart.is_player else Color.WHITE
		l.outline_modulate = Color(0.1, 0.05, 0.02)
		add_child(l)
		l.global_position = kart.global_position + Vector3.UP * 3.3
		_tags.append(l)


func _build_ui(title: String, lines: PackedStringArray) -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 11
	add_child(_layer)
	_top = _bar(Control.PRESET_TOP_WIDE, 0.0, 58.0)
	_bottom = _bar(Control.PRESET_BOTTOM_WIDE, -58.0, 0.0)
	var card := VBoxContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_left = 60.0
	card.offset_bottom = -84.0
	card.offset_top = -84.0
	card.add_theme_constant_override("separation", 2)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(card)
	card.add_child(UIStyle.label(title, 68, UIStyle.YELLOW, 14))
	for line in lines:
		card.add_child(UIStyle.label(line, 28, Color.WHITE, 8))
	var hint: Label = UIStyle.label("Toque para pular", 20, Color(1, 1, 1, 0.75), 5)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -40.0
	hint.offset_bottom = -14.0
	_layer.add_child(hint)
	_veil = ColorRect.new()
	_veil.color = Color(0.04, 0.02, 0.0, 0.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_veil)
	# o letreiro entra deslizando
	card.modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(card, "modulate:a", 1.0, 0.35).set_delay(0.25)
	tw.tween_property(card, "offset_left", 60.0, 0.5).from(-260.0).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _bar(preset: Control.LayoutPreset, top: float, bottom: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.04, 0.02, 0.0)
	r.set_anchors_preset(preset)
	r.offset_top = top
	r.offset_bottom = bottom
	r.offset_left = 0.0
	r.offset_right = 0.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(r)
	return r


# ===================================================================== andamento

func _process(delta: float) -> void:
	if _done or _cam == null:
		return
	var step: float = minf(delta, 0.1) # engasgo do aparelho não pula a tomada
	_age += step
	_t += step
	var total: float = float(_shots[_shot]["time"])
	(_shots[_shot]["move"] as Callable).call(clampf(_t / total, 0.0, 1.0))
	for l in _tags: # nome colado na câmera atrapalha
		l.visible = l.global_position.distance_to(_cam.global_position) > 6.5
	# escurece rapidinho entre uma tomada e outra
	var edge: float = total - _t
	if _t < 0.2 and _shot > 0:
		edge = _t
	_veil.color.a = clampf(1.0 - edge / 0.2, 0.0, 1.0)
	if _t >= total:
		_t = 0.0
		_shot += 1
		if _shot >= _shots.size():
			finish()


func _input(event: InputEvent) -> void:
	if _done or _age < 0.5:
		return
	var press: bool = event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton
	if press and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		finish()


## Acabou, pularam ou a largada foi dada: devolve a câmera ao jogador.
func finish() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(_back):
		_back.make_current()
	for l in _tags:
		l.queue_free()
	finished.emit()
	queue_free()
