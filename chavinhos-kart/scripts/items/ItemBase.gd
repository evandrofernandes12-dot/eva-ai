class_name ItemBase
extends Area3D
## Base de todos os itens usados na pista. Camadas: item = 4 (valor 8), detecta karts = 3 (valor 4).

var type: int = ItemDefs.Type.NONE
var owner_kart: KartController
var net_id: int = -1 # id de rede (-1 = offline)
var lifetime: float = 15.0
var arm_time: float = 0.5 # o dono é imune durante este tempo
var armed: bool = false
var hits_left: int = 1
var radius: float = 0.9   # 0 = não encosta em ninguém
var _shape: SphereShape3D
var _look: Node3D         # aparência (null no servidor)
var _age: float = 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 4
	monitoring = radius > 0.0
	monitorable = false
	if radius > 0.0:
		_shape = SphereShape3D.new()
		_shape.radius = radius
		var cs := CollisionShape3D.new()
		cs.shape = _shape
		add_child(cs)
		body_entered.connect(_on_body_entered)
	add_to_group("net_items")
	_build_visual()


## Chamado logo depois de criar o item. Sobrescreva e chame super.activate(kart).
func activate(kart: KartController) -> void:
	owner_kart = kart


func _build_visual() -> void:
	pass


## Modelo 3D do item, com a frente virada para -Z como os karts.
func _model(key: String, size: float = 1.0) -> Node3D:
	var m: Node3D = SecretLib.model("itens", key)
	if m == null:
		return null
	var root := Node3D.new()
	add_child(root)
	root.add_child(m)
	m.rotation.y = PI
	root.scale = Vector3.ONE * size
	return root


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= arm_time:
		armed = true
	if _age >= lifetime:
		queue_free()
		return
	_tick(delta)


func _tick(_delta: float) -> void:
	pass


func _on_body_entered(body: Node3D) -> void:
	var k: KartController = body as KartController
	if k == null or hits_left <= 0:
		return
	if k == owner_kart and (not armed or type == ItemDefs.Type.DISCO):
		return
	if k.eliminated or not k.is_multiplayer_authority():
		return # online: só quem controla o kart aplica o acerto
	if net_id >= 0 and NetworkManager.active:
		var gm: Node = get_tree().current_scene
		if gm != null and gm.has_method("send_net"):
			gm.call("send_net", "hit", -1, [net_id])
	if _hit_kart(k) and is_instance_valid(owner_kart) and k != owner_kart:
		owner_kart.rival_hit.emit()
	spend_hit()


## Aplica o efeito. Devolve false se o kart estava protegido.
func _hit_kart(_kart: KartController) -> bool:
	return false


## Gasta um acerto (aqui ou avisado pela rede); no último, o item some.
func spend_hit() -> void:
	hits_left -= 1
	burst(self, global_position, ItemDefs.COLORS.get(type, Color.WHITE) as Color)
	if hits_left <= 0:
		set_deferred("monitoring", false)
		queue_free()


## Estouro de bolinhas coloridas.
static func burst(from: Node3D, at: Vector3, color: Color, amount: int = 22, power: float = 7.0) -> void:
	if NetworkManager.is_headless() or not from.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = power * 0.4
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var m := SphereMesh.new()
	m.radius = 0.16
	m.height = 0.32
	m.radial_segments = 6
	m.rings = 3
	m.material = SecretLib.neon(color.lightened(0.2), 1.2)
	p.mesh = m
	from.get_parent().add_child(p)
	p.global_position = at + Vector3.UP * 0.4
	p.emitting = true
	from.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
