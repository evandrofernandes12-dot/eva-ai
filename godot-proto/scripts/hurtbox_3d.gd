extends Area3D
class_name Hurtbox3D
## Área que recebe dano de armas (WeaponInstance) e projéteis (Projectile3D). Fica como filha do personagem
## (inimigo, chefe ou jogador) e repassa o dano para o hurt() dele, com:
## - flash rápido nas malhas atingidas (material_overlay compartilhado: nenhum material novo por golpe);
## - knockback horizontal (move_and_collide, respeita paredes; chefes quase não são empurrados);
## - micro-hitstop de 0,04 s nos golpes corpo a corpo.

const CAMADA := 32               # camada 6 do Godot: só hurtboxes (as hitboxes e projéteis procuram nela)
const FLASH_DUR := 0.08
const HITSTOP := 0.04
const KNOCK_MELEE := 5.0         # m/s do empurrão de um golpe corpo a corpo
const KNOCK_TIRO := 2.5          # m/s de uma flecha/magia
const KNOCK_FREIO := 18.0        # quanto o empurrão perde por segundo

static var _mat_flash: StandardMaterial3D
static var _em_hitstop := false

var dono: Node3D
var _malhas: Array = []
var _antes: Array = []           # overlays originais (o refino/realce volta depois do flash)
var _flash_t := 0.0
var _kb := Vector3.ZERO
var _kb_mult := 1.0

## Cria e prende uma hurtbox no personagem, do tamanho da cápsula dele.
static func em(personagem: CharacterBody3D, raio := 0.45, altura := 1.8) -> Hurtbox3D:
	var h := Hurtbox3D.new()
	h.name = "Hurtbox3D"
	h.dono = personagem
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	for c in personagem.get_children():   # copia a cápsula do corpo, se houver
		if c is CollisionShape3D and c.shape is CapsuleShape3D:
			cap.radius = (c.shape as CapsuleShape3D).radius * 1.1
			cap.height = (c.shape as CapsuleShape3D).height
			cs.position = c.position
			break
	if cap.height < altura * 0.8 or cs.position == Vector3.ZERO:   # monstro grande: cápsula da altura dele
		cap.radius = raio
		cap.height = altura
		cs.position = Vector3(0, altura * 0.5, 0)
	cs.shape = cap
	h.add_child(cs)
	personagem.add_child(h)
	return h

func _ready() -> void:
	collision_layer = CAMADA
	collision_mask = 0
	monitoring = false           # ela só é encontrada (monitorable); não procura nada: barato
	monitorable = true
	if dono == null:
		dono = get_parent() as Node3D
	var grande: bool = dono.get("fase") != null or float(dono.get("altura") if dono.get("altura") != null else 0.0) > 4.0
	_kb_mult = 0.15 if grande else 1.0
	set_physics_process(false)

func vivo() -> bool:
	return is_instance_valid(dono) and dono.get("_dead") != true

## Recebe um golpe. origem: de onde veio (para o empurrão e para saber se foi de frente).
func receber(dano: int, origem: Vector3, corpo_a_corpo: bool) -> void:
	if not vivo():
		return
	if dono.has_method("hurt_de"):
		dono.hurt_de(dano, origem)
	else:
		dono.hurt(dano)
	_piscar()
	var dir := dono.global_position - origem
	dir.y = 0.0
	if dir.length() > 0.01:
		_kb = dir.normalized() * (KNOCK_MELEE if corpo_a_corpo else KNOCK_TIRO) * _kb_mult
	set_physics_process(true)
	if corpo_a_corpo:
		_hitstop()

func _piscar() -> void:
	if _mat_flash == null:
		_mat_flash = StandardMaterial3D.new()
		_mat_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_flash.disable_fog = true   # aditivo: a neblina somada deixava o brilho leitoso de dia
		_mat_flash.albedo_color = Color(0.85, 0.75, 0.6)
	if _malhas.is_empty():
		for mi in dono.find_children("*", "MeshInstance3D", true, false):
			if mi.get_parent() is BoneAttachment3D or mi.find_parent("WeaponInstance") != null:
				continue
			_malhas.append(mi)
	if _flash_t <= 0.0:
		_antes = _malhas.map(func(mi): return mi.material_overlay if is_instance_valid(mi) else null)
		for mi in _malhas:
			if is_instance_valid(mi):
				mi.material_overlay = _mat_flash
	_flash_t = FLASH_DUR

func _physics_process(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			for i in _malhas.size():
				if is_instance_valid(_malhas[i]):
					_malhas[i].material_overlay = _antes[i] if i < _antes.size() else null
	if _kb.length() > 0.05 and vivo() and dono is CharacterBody3D:
		(dono as CharacterBody3D).move_and_collide(_kb * delta)
		_kb = _kb.move_toward(Vector3.ZERO, KNOCK_FREIO * delta)
	elif _flash_t <= 0.0:
		_kb = Vector3.ZERO
		set_physics_process(false)

## Congela o jogo por 0,04 s (sensação de peso no golpe). Usa tempo real para voltar.
func _hitstop() -> void:
	if _em_hitstop:
		return
	_em_hitstop = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(HITSTOP, true, false, true).timeout
	Engine.time_scale = 1.0
	_em_hitstop = false
