extends Node3D
class_name WeaponInstance
## Arma no mundo. Fica como filha do modelo da arma (assim segue a mão, o arco guiado por IK ou o orbe
## flutuante sem mudar o encaixe ajustado em hero.gd) e acrescenta:
## - hitbox (Area3D) para espada e lança: desligada por padrão, ignora o dono e acerta cada alvo uma vez por golpe;
## - MuzzlePoint (Marker3D) na ponta: de onde saem flechas e magias;
## - flutuação suave opcional (orbe/chama do mago);
## - brilho de refino leve para celular (material_overlay aditivo): +4 a +6 brilho sutil, +7 a +9 aura e partículas.

signal acertou(alvo: Node, hurtbox: Hurtbox3D)   # hurtbox = null quando o alvo não tem uma (usa hurt direto)

var data: WeaponData
var dono: Node3D
var floating_bob := false
var hitbox: Area3D
var muzzle: Marker3D
var _acertados: Array = []
var _ativa := false
var _t := 0.0
var _base_y := 0.0

func configurar(d: WeaponData, o_dono: Node3D) -> void:
	data = d
	dono = o_dono
	var alvo := get_parent() as Node3D
	var bb := _caixa(alvo)
	# ponta = extremidade mais longe da empunhadura, no eixo mais comprido do modelo
	var eixo := 1
	if bb.size.x > bb.size[eixo]:
		eixo = 0
	if bb.size.z > bb.size[eixo]:
		eixo = 2
	var ponta := bb.get_center()
	ponta[eixo] = bb.end[eixo] if absf(bb.end[eixo]) >= absf(bb.position[eixo]) else bb.position[eixo]
	muzzle = Marker3D.new()
	muzzle.name = "MuzzlePoint"
	add_child(muzzle)
	muzzle.position = ponta
	if d.attack_type == WeaponData.AttackType.MELEE and bb.size.length() > 0.01:
		hitbox = Area3D.new()
		hitbox.name = "Hitbox"
		hitbox.monitoring = false
		hitbox.monitorable = false
		hitbox.collision_layer = 0
		hitbox.collision_mask = 1 | 2 | Hurtbox3D.CAMADA   # corpos e hurtboxes
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = bb.size * 1.35 + Vector3.ONE * 0.08   # um pouco maior que a lâmina: golpe rápido no celular não "atravessa"
		cs.shape = bx
		cs.position = bb.get_center()
		hitbox.add_child(cs)
		add_child(hitbox)
	aplicar_refino()

## Liga a hitbox para um golpe (zera a lista de quem já levou).
func ligar_hitbox() -> void:
	if hitbox == null:
		return
	_acertados.clear()
	_ativa = true
	hitbox.monitoring = true

func desligar_hitbox() -> void:
	_ativa = false
	if hitbox != null:
		hitbox.set_deferred("monitoring", false)

func acertos() -> int:
	return _acertados.size()

func _physics_process(delta: float) -> void:
	if floating_bob:
		_t += delta
		position.y = _base_y + sin(_t * 2.4) * 0.04
	if not _ativa or hitbox == null:
		return
	for a in hitbox.get_overlapping_areas():   # primeiro as hurtboxes (flash, empurrão, hitstop)
		var h := a as Hurtbox3D
		if h == null or h.dono == dono or h.dono in _acertados or not h.vivo():
			continue
		_acertados.append(h.dono)
		acertou.emit(h.dono, h)
	for b in hitbox.get_overlapping_bodies():   # corpos sem hurtbox
		if b == dono or b in _acertados or not b.has_method("hurt"):
			continue
		if b.get("_dead") == true:
			continue
		_acertados.append(b)
		acertou.emit(b, null)

## Brilho defensivo (postura de bloqueio): azul-claro aditivo por cima; desligado volta o brilho do refino.
static var _mat_defesa: StandardMaterial3D
func brilho_defesa(ligado: bool) -> void:
	if not ligado:
		aplicar_refino()
		return
	if _mat_defesa == null:
		_mat_defesa = StandardMaterial3D.new()
		_mat_defesa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_defesa.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_defesa.albedo_color = Color(0.25, 0.45, 0.7)
	for mi: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = _mat_defesa

## Brilho do refino em todas as malhas do modelo da arma/escudo.
func aplicar_refino() -> void:
	var r: int = data.refine_level if data != null else 0
	var alvo := get_parent()
	var velho := get_node_or_null("Aura")
	if velho != null:
		velho.free()
	var mat: StandardMaterial3D = null
	if r >= 4:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var forca := 0.08 + 0.05 * (r - 4)   # +4 = 0,08 · +9 = 0,33 (leve para GPU de celular)
		var c := data.custom_glow_color
		mat.albedo_color = Color(c.r * forca, c.g * forca, c.b * forca, 1.0)
	for mi: MeshInstance3D in alvo.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = mat
	if r >= 7:   # aura: faíscas leves em volta da arma
		var p := CPUParticles3D.new()
		p.name = "Aura"
		p.amount = 6 + (r - 7) * 4
		p.lifetime = 1.2
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		var bb := _caixa(alvo as Node3D)
		p.emission_box_extents = bb.size * 0.5
		p.position = bb.get_center()
		p.gravity = Vector3(0, 0.4, 0)
		p.initial_velocity_max = 0.15
		var q := QuadMesh.new()
		q.size = Vector2(0.05, 0.05)
		var mq := StandardMaterial3D.new()
		mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mq.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mq.albedo_color = data.custom_glow_color
		q.material = mq
		p.mesh = q
		add_child(p)

## Caixa das malhas do modelo, no espaço do próprio modelo.
static func _caixa(raiz: Node3D) -> AABB:
	var box := AABB()
	var primeiro := true
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var no: Node = mi
		while no != raiz and no is Node3D:
			t = (no as Node3D).transform * t
			no = no.get_parent()
		var b := t * mi.mesh.get_aabb()
		box = b if primeiro else box.merge(b)
		primeiro = false
	return box
