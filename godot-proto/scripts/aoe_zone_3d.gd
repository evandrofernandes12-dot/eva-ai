extends Area3D
class_name AoEZone3D
## Ataque em área: acerta todas as Hurtbox3D no raio de uma vez (ignora o conjurador e quem não é alvo).
## - instantâneo (duration = 0): Terremoto do lanceiro, Onda do guerreiro;
## - persistente (duration > 0): zona no chão com dano a cada tick_interval (Conjuração do mago).
## Dano + empurrão radial leve (pela Hurtbox3D, a partir do centro). Visual leve: anel/disco aditivo, sem luz
## dinâmica nem sombra.

var conjurador: Node3D
var alvos: Array = []            # se não vazio, só fere estes (os inimigos)
var dano := 10
var raio := 4.0
var duracao := 0.0
var tick := 0.5
var cor := Color(1, 1, 1)
var estilo := "anel"             # "circulo" (zona mágica), "onda" (terremoto), "corte" (projeção da espada)
var tremor := 0.0                # trauma da câmera no impacto (zona persistente: no começo e um pouco a cada tick)
var raio_tremor := 40.0
var _tremeu := false
var visual: Node3D               # spawn_scene da habilidade (se vier); senão o jogo cria por código

var _t := 0.0
var _prox_tick := 0.0
var _feito := false
var _mat: StandardMaterial3D

func _ready() -> void:
	collision_layer = 0
	collision_mask = Hurtbox3D.CAMADA
	monitorable = false
	monitoring = true
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = raio
	cil.height = 4.0
	cs.shape = cil
	cs.position.y = 1.5
	add_child(cs)
	if visual != null:
		add_child(visual)
	else:
		_visual()

const SHADER_RUNAS := preload("res://shaders/mage_rune_circle.gdshader")
const SHADER_TERREMOTO := preload("res://shaders/earthquake_ring.gdshader")
const FADE := 0.4                # s do fade-in/fade-out do círculo do mago
const ONDA_DUR := 0.6            # s da onda do terremoto (progress 0 -> 1)

const COLUNAS_SORTEADAS := 2     # colunas em lugares aleatórios do círculo a cada tick (além das sob os atingidos)
const COLUNAS_MAX := 6           # limite por tick (celular)
var _shader: ShaderMaterial      # círculo do mago ou onda do terremoto (shaders procedurais, sem textura)

func _visual() -> void:
	match estilo:
		"circulo":   # Mago (GROUND_AOE): círculo de runas com fade-in/fade-out na duração da zona
			_plano(SHADER_RUNAS, raio * 2.0)
			_shader.set_shader_parameter("rune_color", cor)
			_shader.set_shader_parameter("fade_alpha", 0.0)
			var tw := create_tween()
			tw.tween_property(_shader, "shader_parameter/fade_alpha", 1.0, FADE)
			tw.tween_interval(maxf(0.0, duracao - FADE * 2.0))
			tw.tween_property(_shader, "shader_parameter/fade_alpha", 0.0, FADE)
			var p := CPUParticles3D.new()   # faíscas subindo (poucos quads aditivos)
			p.amount = 12
			p.lifetime = 1.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = raio * 0.8
			p.direction = Vector3.UP
			p.gravity = Vector3(0, 1.5, 0)
			p.initial_velocity_max = 0.6
			var q := QuadMesh.new()
			q.size = Vector2(0.09, 0.09)
			var mq := StandardMaterial3D.new()
			mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mq.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mq.albedo_color = cor
			q.material = mq
			p.mesh = q
			p.position.y = 0.3
			p.scale = Vector3(1, 0.15, 1)
			add_child(p)
		"onda":   # Lanceiro (RADIAL_SLAM): onda de choque com fissuras; progress 0 -> 1 a partir do impacto
			_plano(SHADER_TERREMOTO, raio * 2.2)
			_shader.set_shader_parameter("shock_color", cor)
			_shader.set_shader_parameter("progress", 0.0)
			create_tween().tween_property(_shader, "shader_parameter/progress", 1.0, ONDA_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_:   # Guerreiro (corte) e outros: anel aditivo que abre rápido
			_mat = StandardMaterial3D.new()
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mat.albedo_color = Color(cor * 0.7, 0.9)
			var anel := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = raio * 0.9
			tor.outer_radius = raio
			tor.rings = 32
			tor.ring_segments = 6
			tor.material = _mat
			anel.mesh = tor
			anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			anel.position.y = 0.06
			anel.scale = Vector3.ONE * 0.2
			add_child(anel)
			create_tween().tween_property(anel, "scale", Vector3(1, 1.5, 1), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Plano deitado 3 cm acima do chão com um dos shaders procedurais.
func _plano(sh: Shader, lado: float) -> void:
	_shader = ShaderMaterial.new()
	_shader.shader = sh
	var pm := PlaneMesh.new()
	pm.size = Vector2(lado, lado)
	pm.material = _shader
	var mi := MeshInstance3D.new()
	mi.name = "Chao"
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.03
	add_child(mi)

func _physics_process(delta: float) -> void:
	_t += delta
	if duracao <= 0.0:
		if not _feito and _t > 0.02:   # 1 passo de física para a área ver as hurtboxes
			_feito = true
			_acertar()
		if _mat != null:
			_mat.albedo_color.a = maxf(0.0, 0.9 - _t * 2.2)
		if _t > (ONDA_DUR + 0.05 if estilo == "onda" else 0.45):
			queue_free()
		return
	if _t >= _prox_tick and _t > 0.02:
		_prox_tick = _t + tick
		_acertar()
	if _t > duracao - 0.4 and _mat != null:
		_mat.albedo_color.a = maxf(0.0, (duracao - _t) / 0.4 * 0.9)
	if _t >= duracao:
		queue_free()

func _acertar() -> void:
	var centro := global_position
	if tremor > 0.0 and not (_tremeu and estilo == "circulo"):   # mago: nos ticks quem treme são as colunas
		CameraShake3D.shake(get_tree(), tremor * 0.25 if _tremeu else tremor, centro, raio_tremor)
	_tremeu = true
	var pontos: Array = []   # mago: colunas de energia sob os atingidos e em lugares sorteados
	var ja := []
	for a in get_overlapping_areas():
		var h := a as Hurtbox3D
		if h == null or not h.vivo() or h.dono == conjurador or h.dono in ja:
			continue
		if not alvos.is_empty() and not (h.dono in alvos):
			continue
		var v := h.dono.global_position - centro
		v.y = 0.0
		if v.length() > raio + 0.6:   # a cápsula pode encostar na borda do cilindro: confere o raio de verdade
			continue
		ja.append(h.dono)
		h.receber(dano, centro, false)
		pontos.append(Vector3(h.dono.global_position.x, centro.y, h.dono.global_position.z))
	if estilo == "circulo" and duracao > 0.0:
		for i in COLUNAS_SORTEADAS:
			var a := randf() * TAU
			var d := sqrt(randf()) * raio * 0.9
			pontos.append(centro + Vector3(cos(a) * d, 0.0, sin(a) * d))
		for p: Vector3 in pontos.slice(0, COLUNAS_MAX):
			var b := MageTickBurst.CENA.instantiate() as MageTickBurst
			get_parent().add_child(b)
			b.global_position = p
			b.play(cor)
