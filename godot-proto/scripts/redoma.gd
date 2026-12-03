extends Node3D
## Redoma do mago (botão DEFESA): campo de força que sobe do chão onde o cajado bateu. Fica presa ao
## jogador enquanto ele defende; pulsa quando segura um golpe (pulso()) e baixa ao soltar (fechar()).

const SHADER := preload("res://shaders/redoma.gdshader")
const SOBE := 0.3            # s para a redoma subir inteira
const ATRASO := 0.12         # s entre o toque do botão e o cajado bater no chão

var cor := Color(0.3, 0.6, 1.0)
var raio := 1.7
var _sm: ShaderMaterial
var _fechando := false

func _ready() -> void:
	var sp := SphereMesh.new()
	sp.radius = raio
	sp.height = raio
	sp.is_hemisphere = true
	sp.radial_segments = 32
	sp.rings = 12
	_sm = ShaderMaterial.new()
	_sm.shader = SHADER
	_sm.set_shader_parameter("cor", cor)
	_sm.set_shader_parameter("raio", raio)
	_sm.set_shader_parameter("abre", 0.0)
	sp.material = _sm
	var mi := MeshInstance3D.new()
	mi.mesh = sp
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw := create_tween()
	tw.tween_interval(ATRASO)
	tw.tween_callback(_bater)
	tw.tween_method(func(v: float): _sm.set_shader_parameter("abre", v), 0.0, 1.0, SOBE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## O cajado bate no chão: onda de luz, faíscas e poeira na base, tremor leve.
func _bater() -> void:
	var pai := get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var c := global_position
	Vfx.brilho(pai, c + Vector3(0, 0.15, 0), cor, raio * 0.7, 0.25)
	Vfx.faiscas(pai, c + Vector3(0, 0.1, 0), cor, 30, 1.6)
	CameraShake3D.shake(get_tree(), 0.15, c, 25.0)
	Som.efeito("magia", c)

## Segurou um golpe: a redoma acende inteira por um instante.
func pulso() -> void:
	if _sm == null or _fechando:
		return
	var tw := create_tween()
	tw.tween_method(func(v: float): _sm.set_shader_parameter("impacto", v), 1.0, 0.0, 0.35)

func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	var tw := create_tween()
	tw.tween_method(func(v: float): _sm.set_shader_parameter("forca", v), 1.0, 0.0, 0.25)
	tw.tween_callback(queue_free)
