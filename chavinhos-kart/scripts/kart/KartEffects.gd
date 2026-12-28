class_name KartEffects
extends Node3D
## O que aparece em volta do kart: bolha do escudo, bloco de gelo, ampulheta de quem está lento, gosma
## grudada e o vento do vácuo. Os modelos só são criados na primeira vez em que são usados.

var _parts: Dictionary = {}
var _wind: CPUParticles3D
var _t: float = 0.0


func step(delta: float, k: KartController) -> void:
	_t += delta
	var shield: Node3D = _show("escudo", k.shield_timer > 0.0, 1.25)
	if shield != null:
		shield.position.y = 1.1
		shield.rotation.y += delta * 2.6
		shield.visible = k.shield_timer > 2.0 or k.is_remote or int(_t * 8.0) % 2 == 0 # pisca quando vai acabar
	_show("gelo", k.frozen and k.spin_timer > 0.0, 1.0)
	var clock: Node3D = _show("relogio", k.slow_timer > 0.0, 0.42)
	if clock != null:
		clock.position.y = 3.2
		clock.rotation.y += delta * 3.0
	var slime: Node3D = _show("poca", k.sticky_timer > 0.0, 1.0)
	if slime != null:
		slime.position.y = 0.05
	_blow(k.draft_time > 0.25)


func _show(key: String, on: bool, size: float) -> Node3D:
	if not _parts.has(key):
		if not on:
			return null
		var m: Node3D = SecretLib.model("itens", key)
		if m == null:
			return null
		m.scale = Vector3.ONE * size
		add_child(m)
		_parts[key] = m
	var n: Node3D = _parts[key] as Node3D
	n.visible = on
	return n if on else null


## Riscos de vento passando pelo kart que está no vácuo.
func _blow(on: bool) -> void:
	if _wind == null:
		if not on:
			return
		_wind = CPUParticles3D.new()
		_wind.amount = 26
		_wind.lifetime = 0.35
		_wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_wind.emission_box_extents = Vector3(1.7, 1.0, 0.5)
		_wind.position = Vector3(0, 1.2, -3.0)
		_wind.direction = Vector3(0, 0, 1)
		_wind.spread = 2.0
		_wind.gravity = Vector3.ZERO
		_wind.initial_velocity_min = 16.0
		_wind.initial_velocity_max = 22.0
		_wind.local_coords = true
		var m := BoxMesh.new()
		m.size = Vector3(0.03, 0.03, 1.3)
		m.material = SecretLib.neon(Color(0.85, 0.97, 1.0), 1.1, 0.6)
		_wind.mesh = m
		add_child(_wind)
	_wind.emitting = on
