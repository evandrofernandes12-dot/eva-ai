extends CanvasLayer
class_name TelemetryHUD
## Telemetria em tempo real (autoload "Telemetria"): painel discreto no alto à esquerda, logo abaixo do painel
## de vida, com FPS, chamadas de desenho, nós ativos e VRAM (MB), atualizado a cada 0,25 s. Texto vermelho
## com FPS abaixo de 45. F3 mostra/esconde; tocar no painel alterna entre normal e bem transparente.

const INTERVALO := 0.25
const FPS_ALERTA := 45.0
const POS := Vector2(14, 132)            # abaixo do PainelStatus (que fica em 14, 12)
const OPACIDADES := [1.0, 0.3]

var _painel: PanelContainer
var _texto: Label
var _t := 0.0
var _op := 0

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_painel = PanelContainer.new()
	_painel.position = POS
	_painel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_painel.add_theme_stylebox_override("panel", sb)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 13)
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_texto.add_theme_constant_override("outline_size", 4)
	_painel.add_child(_texto)
	add_child(_painel)
	_painel.gui_input.connect(_toque)
	_atualizar()

func _toque(ev: InputEvent) -> void:
	if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed):
		_op = (_op + 1) % OPACIDADES.size()
		_painel.modulate.a = OPACIDADES[_op]
		_painel.accept_event()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F3:
		_painel.visible = not _painel.visible

func _process(delta: float) -> void:
	_t += delta
	if _t < INTERVALO or not _painel.visible:
		return
	_t = 0.0
	_atualizar()

func _atualizar() -> void:
	var fps := Engine.get_frames_per_second()
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var nos := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	_texto.text = "FPS %d   Draw %d\nNós %d   VRAM %.0f MB" % [fps, dc, nos, vram]
	_texto.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25) if fps < FPS_ALERTA else Color(0.75, 1.0, 0.75))

## Valores atuais (para testes e registro).
func amostra() -> Dictionary:
	return {"fps": Engine.get_frames_per_second(),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"nos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0}
