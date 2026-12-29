extends CanvasLayer
## Troca de cena com fade preto.

var _rect: ColorRect
var _busy: bool = false
var _queued: String = ""
var _rotate_hint: Control
## Enquanto true, a tela de carregamento continua na frente (a corrida libera quando estiver pronta).
var hold: bool = false
var _loading: Control
var _bar: ProgressBar
var _loading_text: Label


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0.04, 0.02, 0.0, 0.0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_build_loading()
	_build_rotate_hint()


func _build_loading() -> void:
	_loading = CenterContainer.new()
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading.visible = false
	add_child(_loading)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	_loading.add_child(col)
	var l: Label = UIStyle.label("PREPARANDO A CORRIDA...", 48, UIStyle.YELLOW, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	_loading_text = l
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(560, 26)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.01
	col.add_child(_bar)


func progress(value: float) -> void:
	_bar.value = value


## Em celular de pé o jogo fica apertado: pede para girar o aparelho.
func _build_rotate_hint() -> void:
	_rotate_hint = ColorRect.new()
	(_rotate_hint as ColorRect).color = Color(0.08, 0.05, 0.02, 0.96)
	_rotate_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_hint.visible = false
	add_child(_rotate_hint)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_hint.add_child(cc)
	var l: Label = UIStyle.label("Gire o aparelho\npara a horizontal", 44, UIStyle.YELLOW, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cc.add_child(l)


func _process(_delta: float) -> void:
	if _rotate_hint == null:
		return
	var s: Vector2 = get_viewport().get_visible_rect().size
	_rotate_hint.visible = s.y > s.x * 1.05 and Global.rehearsal != "filme"


func go(scene_path: String) -> void:
	if _busy:
		_queued = scene_path # não perde um pedido que chega no meio do fade
		return
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw: Tween = create_tween()
	tw.tween_property(_rect, "color:a", 1.0, 0.2)
	await tw.finished
	if scene_path == Global.SCENE_RACE:
		_bar.value = 0.05
		_loading_text.text = "ATRAVESSANDO O PORTAL..." if Global.secret_running else "PREPARANDO A CORRIDA..."
		_loading.visible = true
		# dois quadros: garante que o aviso apareça antes do trabalho pesado
		await get_tree().process_frame
		await get_tree().process_frame
	hold = false
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	while hold and _queued == "":
		await get_tree().process_frame
	_loading.visible = false
	var tw2: Tween = create_tween()
	tw2.tween_property(_rect, "color:a", 0.0, 0.25)
	await tw2.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	if _queued != "":
		var next: String = _queued
		_queued = ""
		go(next)
