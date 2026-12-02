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

func _visual() -> void:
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
	add_child(anel)
	match estilo:
		"circulo":   # disco translúcido + anel interno girando
			var disco := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = raio
			cm.bottom_radius = raio
			cm.height = 0.02
			cm.radial_segments = 32
			var md := _mat.duplicate() as StandardMaterial3D
			md.albedo_color = Color(cor * 0.35, 0.12)
			cm.material = md
			disco.mesh = cm
			disco.position.y = 0.04
			disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(disco)
			var dentro := MeshInstance3D.new()
			var t2 := TorusMesh.new()
			t2.inner_radius = raio * 0.55
			t2.outer_radius = raio * 0.6
			t2.rings = 6   # hexágono: parece um selo mágico
			t2.ring_segments = 4
			t2.material = _mat
			dentro.mesh = t2
			dentro.name = "Selo"
			dentro.position.y = 0.07
			add_child(dentro)
			var p := CPUParticles3D.new()   # faíscas subindo
			p.amount = 16
			p.lifetime = 1.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = raio * 0.8
			p.direction = Vector3.UP
			p.gravity = Vector3(0, 1.5, 0)
			p.initial_velocity_max = 0.6
			var q := QuadMesh.new()
			q.size = Vector2(0.09, 0.09)
			var mq := _mat.duplicate() as StandardMaterial3D
			mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			q.material = mq
			p.mesh = q
			p.position.y = 0.3
			p.scale = Vector3(1, 0.15, 1)
			add_child(p)
		"onda", "corte":   # o anel nasce pequeno e abre rápido
			anel.scale = Vector3.ONE * 0.2
			var tw := create_tween()
			tw.tween_property(anel, "scale", Vector3(1, 3 if estilo == "onda" else 1.5, 1), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	_t += delta
	var sel := get_node_or_null("Selo") as Node3D
	if sel != null:
		sel.rotation.y += delta * 1.5
	if duracao <= 0.0:
		if not _feito and _t > 0.02:   # 1 passo de física para a área ver as hurtboxes
			_feito = true
			_acertar()
		if _mat != null:
			_mat.albedo_color.a = maxf(0.0, 0.9 - _t * 2.2)
		if _t > 0.45:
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
	if tremor > 0.0:
		CameraShake3D.shake(get_tree(), tremor * 0.25 if _tremeu else tremor, centro, raio_tremor)
		_tremeu = true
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
