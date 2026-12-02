extends Node
class_name CameraShake3D
## Tremor de câmera leve (celular): filho da Camera3D, só mexe em h_offset, v_offset e rotation.z
## (não briga com o look_at da câmera, que roda antes: process_priority alto). Trauma de 0 a 1 que cai
## com o tempo; a força do tremor é trauma² (decaimento quadrático). Ao acabar, zera tudo.
## Uso: CameraShake3D.shake(get_tree(), 0.5, posicao_do_impacto, 25.0)

const GRUPO := "camera_shake"
@export var max_offset := 0.5           # m de deslocamento da imagem no trauma máximo
@export var max_roll := 0.06            # rad de giro (rotation.z) no trauma máximo
@export var decaimento := 1.0           # trauma perdido por segundo
@export var velocidade_ruido := 28.0    # rapidez do tremor

var trauma := 0.0
var _cam: Camera3D
var _ruido := FastNoiseLite.new()
var _t := 0.0
var _ativo := false

func _ready() -> void:
	_cam = get_parent() as Camera3D
	add_to_group(GRUPO)
	process_priority = 100   # depois da câmera do jogo (main._camera)
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ruido.frequency = 0.5
	_ruido.seed = randi()
	set_process(false)

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)
	if trauma > 0.0:
		_ativo = true
		set_process(true)

## Trauma que diminui com a distância até a câmera (0 fora do raio).
func add_trauma_at_position(amount: float, source_pos: Vector3, max_radius: float) -> void:
	if _cam == null or max_radius <= 0.0:
		return
	var d := _cam.global_position.distance_to(source_pos)
	if d >= max_radius:
		return
	add_trauma(amount * (1.0 - d / max_radius))

## Treme todas as câmeras com tremor. world_pos = null: no mesmo tanto, onde quer que estejam.
static func shake(tree: SceneTree, amount: float, world_pos = null, radius := 30.0) -> void:
	if tree == null:
		return
	for n in tree.get_nodes_in_group(GRUPO):
		if world_pos == null:
			n.add_trauma(amount)
		else:
			n.add_trauma_at_position(amount, world_pos, radius)

func _process(delta: float) -> void:
	if _cam == null:
		return
	trauma = maxf(0.0, trauma - decaimento * delta)
	if trauma <= 0.0:
		if _ativo:
			_cam.h_offset = 0.0
			_cam.v_offset = 0.0
			_cam.rotation.z = 0.0
			_ativo = false
		set_process(false)
		return
	_t += delta * velocidade_ruido
	var forca := trauma * trauma
	_cam.h_offset = max_offset * forca * _ruido.get_noise_2d(_t, 0.0)
	_cam.v_offset = max_offset * forca * _ruido.get_noise_2d(0.0, _t)
	_cam.rotation.z = max_roll * forca * _ruido.get_noise_2d(_t, _t)
