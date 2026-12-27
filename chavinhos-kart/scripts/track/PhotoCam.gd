class_name PhotoCam
extends Camera3D
## Câmera de conferência do cenário (só liga com o argumento --foto=x,y,z,alvox,alvoy,alvoz;...).
## Mostra cada ponto por 3 segundos, em ciclo.

var _shots: Array[PackedFloat64Array] = []
var _began: int = 0


static func attach(track: Node3D) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			var cam := PhotoCam.new()
			for s in a.trim_prefix("--foto=").split(";"):
				var v: PackedFloat64Array = s.split_floats(",")
				if v.size() == 6:
					cam._shots.append(v)
			track.add_child(cam)


func _ready() -> void:
	far = 1500.0
	fov = 65.0


func _process(_delta: float) -> void:
	if _shots.is_empty():
		return
	if not current:
		_began = Time.get_ticks_msec()
		make_current()
	var v: PackedFloat64Array = _shots[(Time.get_ticks_msec() - _began) / 3000 % _shots.size()]
	look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3.UP)
