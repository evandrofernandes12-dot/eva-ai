extends Node3D
class_name MageTickBurst
## Erupção de energia de um tick do círculo rúnico do mago: coluna de feixes subindo (energy_pillar.gdshader)
## que nasce larga e baixa e fica alta e fina em 0,38 s, mais 18 faíscas subindo em anel. Some sozinha.
## Uso: var b := MageTickBurst.CENA.instantiate(); pai.add_child(b); b.global_position = p; b.play(cor)

const CENA := preload("res://scenes/vfx/MageTickBurst.tscn")
const SUBIDA := 0.38             # s da coluna larga/baixa -> alta/fina
const SOME := 0.22               # s do fade depois da subida
const TREMOR := 0.06             # tremor de câmera bem sutil por coluna

@onready var coluna: Node3D = $Coluna
@onready var pilar: MeshInstance3D = $Coluna/Pilar
@onready var faiscas: CPUParticles3D = $Faiscas

static var _malha_faisca: QuadMesh

func play(burst_color: Color) -> void:
	if _malha_faisca == null:
		_malha_faisca = Vfx.quad(0.14, true, true)   # faísca redonda (antes: quadrado)
	faiscas.mesh = _malha_faisca
	faiscas.scale_amount_curve = Vfx.curva([0.0, 1.0, 1.0, 0.0])
	var mat := pilar.get_active_material(0) as ShaderMaterial
	mat.set_shader_parameter("pillar_color", burst_color)
	mat.set_shader_parameter("alpha_fade", 0.0)
	faiscas.color = burst_color.lerp(Color.WHITE, 0.35)
	faiscas.restart()
	faiscas.emitting = true
	coluna.scale = Vector3(1.8, 0.15, 1.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(coluna, "scale", Vector3(0.35, 1.0, 0.35), SUBIDA).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "shader_parameter/alpha_fade", 1.0, SUBIDA * 0.3)
	tw.chain().tween_property(mat, "shader_parameter/alpha_fade", 0.0, SOME)
	CameraShake3D.shake(get_tree(), TREMOR, global_position, 20.0)
	# some quando a coluna e as faíscas acabam
	get_tree().create_timer(maxf(SUBIDA + SOME, faiscas.lifetime) + 0.05).timeout.connect(queue_free)
