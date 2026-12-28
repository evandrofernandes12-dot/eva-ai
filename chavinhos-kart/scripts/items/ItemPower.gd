class_name ItemPower
extends ItemBase
## Itens que agem na hora: Martelo do Trovão, Escudo Rúnico, Mini-Portal, Relógio do Tempo e Foguete Cometa.
## Ficam presos ao kart de quem usou. Online, cada aparelho aplica o efeito só nos karts que controla.

const HAMMER_AT: float = 0.4      # o martelo bate no chão
const HAMMER_REACH: float = 14.0
const CLOCK_TIME: float = 3.0
const ROCKET_POWER: float = 13.0
const ROCKET_TIME: float = 2.4
const SHIELD_TIME: float = 12.0
const PORTAL_JUMP: float = 45.0

var _struck: bool = false
var _ring: MeshInstance3D
var _exit: Node3D                 # segundo anel do portal


func _ready() -> void:
	radius = 0.0
	lifetime = {ItemDefs.Type.MARTELO: 0.95, ItemDefs.Type.ESCUDO: 0.05, ItemDefs.Type.PORTAL: 1.1,
		ItemDefs.Type.RELOGIO: 1.6, ItemDefs.Type.FOGUETE: ROCKET_TIME}.get(type, 1.0)
	super._ready()


func _build_visual() -> void:
	match type:
		ItemDefs.Type.MARTELO:
			_look = _model("martelo", 1.7)
		ItemDefs.Type.PORTAL:
			_look = _model("portal", 1.9)
		ItemDefs.Type.RELOGIO:
			_look = _model("relogio", 1.1)
		ItemDefs.Type.FOGUETE:
			_look = _model("foguete", 1.0) # um de cada lado do kart
			if _look != null:
				var twin: Node3D = _look.get_child(0).duplicate() as Node3D
				_look.add_child(twin)
				(_look.get_child(0) as Node3D).position.x = -2.5
				twin.position.x = 2.5


func activate(kart: KartController) -> void:
	super.activate(kart)
	global_position = kart.global_position
	rotation.y = kart.rotation.y
	var mine: bool = kart.is_multiplayer_authority()
	match type:
		ItemDefs.Type.FOGUETE:
			if mine:
				kart.apply_boost(ROCKET_POWER, ROCKET_TIME)
		ItemDefs.Type.ESCUDO:
			if mine:
				kart.shield_timer = SHIELD_TIME
			AudioManager.play_near("escudo", kart)
		ItemDefs.Type.RELOGIO:
			AudioManager.play_near("relogio", kart, 90.0)
			for other in _rivals():
				if other.is_multiplayer_authority():
					other.slow_down(CLOCK_TIME)
		ItemDefs.Type.PORTAL:
			AudioManager.play_near("portal_entra", kart)
			if mine:
				kart.warp_ahead(PORTAL_JUMP)
				kart.warped.emit()
	_tick(0.0)


func _rivals() -> Array[KartController]:
	var out: Array[KartController] = []
	for node in get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other != null and other != owner_kart and not other.eliminated and not other.finished:
			out.append(other)
	return out


func _tick(_delta: float) -> void:
	if not is_instance_valid(owner_kart):
		queue_free()
		return
	if type != ItemDefs.Type.PORTAL: # o portal fica onde foi aberto
		global_position = owner_kart.global_position
		rotation.y = owner_kart.rotation.y
	if type == ItemDefs.Type.MARTELO and not _struck and _age >= HAMMER_AT:
		_struck = true
		_strike()
	if _look != null:
		_animate()


func _strike() -> void:
	AudioManager.play_near("trovao", owner_kart, 70.0)
	for other in _rivals():
		if other.global_position.distance_to(global_position) > HAMMER_REACH:
			continue
		var bolt: Node3D = _model("raio", 1.0)
		if bolt != null:
			bolt.top_level = true
			bolt.global_position = other.global_position
		burst(self, other.global_position, Color(0.6, 0.95, 1.0))
		if other.is_multiplayer_authority() and other.spin_out(1.2):
			owner_kart.rival_hit.emit()
	if _look == null:
		return
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 6
	_ring.mesh = t
	_ring.material_override = SecretLib.neon(Color(0.45, 0.9, 1.0), 1.5, 0.8)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.4
	add_child(_ring)


func _animate() -> void:
	match type:
		ItemDefs.Type.MARTELO: # sobe, gira e desce batendo
			var k: float = clampf(_age / HAMMER_AT, 0.0, 1.0)
			_look.position = Vector3(0, 4.6 - 2.0 * k * k * k, -0.6 * k)
			_look.rotation.x = 0.7 - 2.1 * k * k * k
			if _ring != null:
				var r: float = clampf((_age - HAMMER_AT) / 0.35, 0.02, 1.0)
				_ring.scale = Vector3(HAMMER_REACH * r, 1.0, HAMMER_REACH * r)
				_ring.visible = r < 1.0
			for c in get_children(): # os raios piscam e somem
				if c is Node3D and c != _look and c != _ring:
					(c as Node3D).visible = _age < HAMMER_AT + 0.35 and int(_age * 30.0) % 3 != 0
			_look.scale = Vector3.ONE * 1.7 * clampf((lifetime - _age) * 6.0, 0.01, 1.0)
		ItemDefs.Type.RELOGIO:
			var grow: float = minf(minf(_age * 6.0, (lifetime - _age) * 4.0), 1.0)
			_look.position.y = 4.3
			_look.scale = Vector3.ONE * maxf(grow, 0.01) * 1.1
			_look.rotation.z = smoothstep(0.2, 0.9, _age) * PI # a ampulheta vira
		ItemDefs.Type.FOGUETE:
			_look.position = Vector3(0, 0.95 + sin(_age * 40.0) * 0.03, 0.5)
			_look.scale = Vector3.ONE * clampf(minf(_age * 8.0, (lifetime - _age) * 6.0), 0.01, 1.0) * 0.55
		ItemDefs.Type.PORTAL:
			var k: float = clampf(minf(_age * 9.0, (lifetime - _age) * 3.0), 0.01, 1.0)
			_look.position.y = 1.8
			_look.scale = Vector3.ONE * 1.9 * k
			(_look.get_child(0) as Node3D).rotation.z = _age * 3.0
			if _exit == null and _age > 0.18: # o anel de saída aparece onde o kart ressurgiu
				_exit = _model("portal", 1.9)
				_exit.top_level = true
				_exit.global_position = owner_kart.global_position + Vector3.UP * 1.8 - owner_kart.global_basis.z * -2.0
				_exit.rotation.y = owner_kart.rotation.y
				burst(self, owner_kart.global_position, Color(0.6, 0.6, 1.0))
			if _exit != null:
				_exit.scale = Vector3.ONE * 1.9 * k
