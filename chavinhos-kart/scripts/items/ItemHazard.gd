class_name ItemHazard
extends ItemBase
## Gosma da Runa: poça grudenta deixada atrás do kart. Quem passa por cima fica preso por um instante.


func _ready() -> void:
	lifetime = 30.0
	arm_time = 0.9
	radius = 1.6
	super._ready()


func _build_visual() -> void:
	_look = _model("poca", 0.1)


func activate(kart: KartController) -> void:
	super.activate(kart)
	var fwd: Vector3 = -kart.global_transform.basis.z
	fwd.y = 0.0
	global_position = kart.global_position - fwd.normalized() * 4.0
	global_position.y = 0.0
	if kart.path != null:
		var at: Dictionary = kart.path.locate(global_position)
		global_position.y = kart.path.floor_y(float(at["dist"]), float(at["lateral"]))
	rotation.y = kart.rotation.y + PI # os olhos encaram quem vem atrás
	AudioManager.play_near("gosma", kart)


func _tick(_delta: float) -> void:
	if _look == null:
		return
	var grow: float = minf(_age * 4.0, 1.0)
	var wobble: float = sin(_age * 5.0) * 0.05
	_look.scale = Vector3(grow * (1.0 + wobble), grow * (1.0 - wobble * 2.0), grow * (1.0 + wobble))


func _hit_kart(k: KartController) -> bool:
	AudioManager.play_near("gosma", k)
	return k.get_stuck()
