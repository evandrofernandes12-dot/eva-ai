extends Control
class_name SkillButtonSlot
## Botão redondo de habilidade com recarga: um véu escuro radial (TextureProgressBar, sentido horário) que
## diminui enquanto recarrega e a contagem no meio (segundos inteiros; décimos abaixo de 1 s).

signal acionado(slot_index: int)

@export var slot_index := 0
@export var cor := Color(1.0, 0.6, 0.2)

@onready var botao: Button = $Button
@onready var recarga: TextureProgressBar = $Recarga
@onready var contagem: Label = $Contagem
@onready var nome: Label = $Nome

var _falta := 0.0
var _total := 0.0

func _ready() -> void:
	pivot_offset = size * 0.5
	var tam := size.x
	for estado: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		var ligado := estado in ["pressed", "hover_pressed"]
		sb.bg_color = Color(0.05, 0.07, 0.12, 0.7 if ligado else 0.55)
		sb.border_color = Color(cor, 0.85 if ligado else 0.5)
		sb.set_border_width_all(5 if ligado else 3)
		sb.set_corner_radius_all(int(tam / 2.0))
		sb.shadow_color = Color(cor, 0.45 if ligado else 0.0)
		sb.shadow_size = 14 if ligado else 0
		botao.add_theme_stylebox_override(estado, sb)
	botao.pressed.connect(func(): acionado.emit(slot_index))
	botao.button_down.connect(func(): scale = Vector2.ONE * 0.9)
	botao.button_up.connect(func(): scale = Vector2.ONE)
	recarga.value = 0.0
	contagem.text = ""
	set_process(false)

func definir(texto: String) -> void:
	nome.text = texto.to_upper()

## Começa a recarga visual (duração em segundos).
func start_cooldown(duration: float) -> void:
	if duration <= 0.0:
		return
	_total = duration
	_falta = duration
	recarga.max_value = duration
	recarga.value = duration
	_mostrar()
	set_process(true)

func em_recarga() -> bool:
	return _falta > 0.0

func _process(delta: float) -> void:
	_falta = maxf(0.0, _falta - delta)
	recarga.value = _falta
	_mostrar()
	if _falta <= 0.0:
		set_process(false)

func _mostrar() -> void:
	if _falta <= 0.0:
		contagem.text = ""
		botao.modulate = Color(1, 1, 1)
	else:
		contagem.text = ("%.1f" % _falta) if _falta < 1.0 else str(ceili(_falta))
		botao.modulate = Color(0.75, 0.75, 0.8)
