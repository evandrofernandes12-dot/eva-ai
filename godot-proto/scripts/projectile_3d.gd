extends Area3D
class_name Projectile3D
## Projétil leve para celular. Dois modos:
## - ARROW: balístico com gravidade suave, sempre virado para onde voa;
## - MAGIC: reto, com OmniLight3D de alcance curto (sem sombra) e impacto com clarão.
## Ignora o atirador, aplica o dano herdado da arma/cajado (com dano em área opcional) e some ao bater
## ou depois de VIDA segundos. A colisão é por raio entre o quadro anterior e o atual (não "atravessa"
## alvos em FPS baixo); a forma da Area3D pega o que encostar de lado.

enum Modo { ARROW, MAGIC }

const VIDA := 3.0
const MASCARA := 1 | Hurtbox3D.CAMADA   # corpos do mundo (camada 1) e hurtboxes

var modo: Modo = Modo.ARROW
var velocidade := 34.0
var gravidade := 4.0             # m/s² (só ARROW): queda suave
var guia := 3.0                  # rad/s de correção em direção ao alvo (ajuda a acertar no celular; 0 = sem)
var dano := 10
var area_dano := 0.0             # raio do dano em área (bola de fogo); 0 = só o alvo atingido
var cor := Color(1.0, 0.85, 0.4)
var atirador: Node3D
var alvo: Node3D
var alvos: Array = []            # se não vazio, só fere quem está aqui (os inimigos, para os tiros do jogador)
var jogo: Node
var fogo := false                # flecha de fogo (arco encantado): brasa na ponta, rastro e explosão em área
var escala := 1.0                # tamanho do fogo/colisão (flechas grandes da habilidade do arqueiro)
var guia_depois := 0.0           # s antes de começar a curvar para o alvo (leque abre primeiro)

var _vel := Vector3.ZERO
var _t := 0.0
var _acabou := false
var _ignorar: Array[RID] = []

## Cria, posiciona e lança. visual: o modelo (flecha) ou nada (MAGIC cria a esfera).
## cfg: outros campos antes de entrar na cena (atirador, alvos, jogo, area_dano, cor, velocidade...).
static func lancar(pai: Node, de: Vector3, o_alvo: Node3D, o_modo: Modo, o_dano: int, visual: Node3D = null, cfg := {}) -> Projectile3D:
	var p := Projectile3D.new()
	p.modo = o_modo
	p.alvo = o_alvo
	p.dano = o_dano
	if o_modo == Modo.MAGIC:
		p.velocidade = 24.0
	for k: String in cfg:
		p.set(k, cfg[k])
	if visual != null:
		p.add_child(visual)
	pai.add_child(p)
	p.global_position = de
	p.mirar()
	return p

func _ready() -> void:
	collision_layer = 0
	collision_mask = MASCARA
	monitorable = false
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = (0.25 if modo == Modo.MAGIC else 0.15) * escala
	cs.shape = sp
	add_child(cs)
	body_entered.connect(_tocou)
	area_entered.connect(_tocou)
	if atirador is CollisionObject3D:
		_ignorar.append((atirador as CollisionObject3D).get_rid())
	if fogo:
		_brasa()
	if modo == Modo.MAGIC:
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.22 if area_dano > 0.0 else 0.13
		sph.height = sph.radius * 2.0
		sph.radial_segments = 12
		sph.rings = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = cor
		sph.material = mat
		mi.mesh = sph
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		add_child(Vfx.bola_luz(sph.radius * 7.0, Color(cor.r, cor.g, cor.b, 0.85)))   # halo suave
		var rastro := Vfx.orbes(0.05, cor, 20)   # rastro de brilhos que ficam para trás
		rastro.local_coords = false
		rastro.lifetime = 0.45
		rastro.initial_velocity_min = 0.1
		rastro.initial_velocity_max = 0.4
		rastro.tangential_accel_min = 0.0
		rastro.tangential_accel_max = 0.0
		rastro.scale_amount_min = 1.2
		rastro.scale_amount_max = 2.0
		add_child(rastro)
		var luz := OmniLight3D.new()
		luz.light_color = cor
		luz.light_energy = 1.6
		luz.omni_range = 3.0
		luz.shadow_enabled = false
		add_child(luz)

## Flecha em chamas: bola de fogo suave na ponta + chamas e brasas que ficam para trás (sem luz dinâmica).
func _brasa() -> void:
	var mi := Vfx.bola_luz(0.55 * escala, Color(1.0, 0.6, 0.2))
	mi.position = Vector3(0, 0, -0.45 * escala)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var ch := Vfx.chamas(Vector3(0.05, 0.05, 0.25) * escala, 0.22 * escala, int(36 * escala), cor)
	ch.position = Vector3(0, 0, -0.25 * escala)
	add_child(ch)

## Velocidade inicial: direto no alvo; a flecha sobe o bastante para a gravidade trazê-la de volta.
func mirar() -> void:
	var dest := _ponto_alvo() if alvo != null else global_position - global_basis.z * 20.0
	var to := dest - global_position
	var t := to.length() / velocidade
	_vel = to.normalized() * velocidade
	if modo == Modo.ARROW:
		_vel.y += 0.5 * gravidade * t
	_alinhar()

func _ponto_alvo() -> Vector3:
	return alvo.global_position + Vector3(0, 1.1 * clampf(alvo.scale.y, 0.5, 4.0), 0)

func _alinhar() -> void:
	if _vel.length() > 0.01 and modo == Modo.ARROW:
		look_at(global_position + _vel, Vector3.UP if absf(_vel.normalized().y) < 0.98 else Vector3.RIGHT)

func _physics_process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	if _t > VIDA or global_position.y < -3.0:
		queue_free()
		return
	if guia > 0.0 and _t > guia_depois and alvo != null and is_instance_valid(alvo) and alvo.get("_dead") != true:
		var quer := (_ponto_alvo() - global_position).normalized() * _vel.length()
		_vel = _vel.slerp(quer, clampf(guia * delta, 0.0, 1.0)) if _vel.length() > 0.01 else quer
	if modo == Modo.ARROW:
		_vel.y -= gravidade * delta
	var de := global_position
	var ate := de + _vel * delta
	var q := PhysicsRayQueryParameters3D.create(de, ate, MASCARA, _ignorar)
	q.collide_with_areas = true
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		global_position = r.position
		if not _tocou(r.collider):   # passou por alguém que não é alvo: ignora e segue
			_ignorar.append(r.rid)
			global_position = ate
	else:
		global_position = ate
	_alinhar()
	if alvo != null and is_instance_valid(alvo) and global_position.distance_to(_ponto_alvo()) < 0.6:
		_tocou(alvo)   # alvo sem colisão própria (ou muito fino): acerta por proximidade

## Devolve true se o projétil parou aqui.
func _tocou(n: Node) -> bool:
	if _acabou or n == null or n == atirador or n.get_parent() == atirador:
		return false
	var hb: Hurtbox3D = n as Hurtbox3D
	var quem: Node = hb.dono if hb != null else n
	if hb == null and n is Node3D:   # corpo com hurtbox própria
		hb = n.get_node_or_null("Hurtbox3D") as Hurtbox3D
	var feribel := quem.has_method("hurt") or hb != null
	if feribel and quem.get("_dead") == true:
		return false
	if feribel and not alvos.is_empty() and not (quem in alvos):
		return false   # aldeões, guardas, animais: a flecha do jogador passa
	if not feribel and (n is CharacterBody3D or n is Area3D):
		return false
	_impacto(quem if feribel else null, hb)
	return true

func _impacto(quem: Node, hb: Hurtbox3D) -> void:
	_acabou = true
	var pos := global_position
	var origem := atirador.global_position if is_instance_valid(atirador) else pos - _vel
	Som.efeito("fogo" if (area_dano > 0.0 or modo == Modo.MAGIC) else "flecha", pos)
	if jogo != null:
		if modo == Modo.MAGIC or fogo:
			jogo.flash(pos, cor, maxf(0.8, area_dano), 0.3)
		if fogo:
			Vfx.explosao_fogo(jogo, pos, maxf(1.0, area_dano))
		elif modo == Modo.MAGIC:
			Vfx.faiscas(jogo, pos, cor, 16, 1.0)
	if area_dano > 0.0:
		CameraShake3D.shake(get_tree(), 0.35 if modo == Modo.MAGIC else 0.2, pos, 32.0)   # explosão do mago / flecha de fogo
		for e in alvos:
			if is_instance_valid(e) and e.get("_dead") != true and (e as Node3D).global_position.distance_to(pos) < area_dano + 1.0:
				_ferir(e, origem)
	elif quem != null:
		if hb != null:
			hb.receber(dano, origem, false)
		else:
			quem.hurt(dano)
	if modo == Modo.ARROW and quem != null and quem is Node3D and not fogo:   # a flecha fica cravada um instante
		set_physics_process(false)
		reparent(quem)
		get_tree().create_timer(0.6).timeout.connect(queue_free)
	else:
		queue_free()

func _ferir(e: Node, origem: Vector3) -> void:
	var h := e.get_node_or_null("Hurtbox3D") as Hurtbox3D
	if h != null:
		h.receber(dano, origem, false)
	else:
		e.hurt(dano)
