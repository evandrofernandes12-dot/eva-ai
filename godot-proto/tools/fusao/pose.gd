extends SceneTree
# Pose do esqueleto do arqueiro para casar com a malha do lobo; imprime juntas em coords da malha.
const S := 0.962
const OFF := Vector3(0.09, -1.0, 0.06)
var POSE := {}
func girar(sk: Skeleton3D, osso: String, eixo: Vector3, ang: float) -> void:
	var i := sk.find_bone(osso)
	var g := sk.get_bone_global_pose(i)
	var p := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
	var nb := Basis(eixo.normalized(), ang) * g.basis
	var loc := pg.basis.inverse() * nb
	sk.set_bone_pose_rotation(i, loc.get_rotation_quaternion())
func posar(sk: Skeleton3D, a: Dictionary) -> void:
	for k in a:
		var v: Array = a[k]
		girar(sk, k, v[0], deg_to_rad(v[1]))
		sk.force_update_all_bone_transforms()
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 3:
		return false
	var m: Node3D = load("res://models/herois/A1.gltf").instantiate()
	root.add_child(m)
	m.get_node(".")
	var sk := Fit.find_node_of(m, "Skeleton3D") as Skeleton3D
	sk.reset_bone_poses()
	var a: Dictionary = (load("/tmp/bake/params.gd") as GDScript).new().P
	posar(sk, a)
	var out := []
	for n in ["Head","neck_01","spine_03","pelvis","upperarm_l","lowerarm_l","hand_l","upperarm_r","lowerarm_r","hand_r","thigh_l","calf_l","foot_l","thigh_r","calf_r","foot_r","ball_l","ball_r"]:
		var i := sk.find_bone(n)
		if i < 0: continue
		var w := sk.global_transform * sk.get_bone_global_pose(i).origin
		var mm := w / S + OFF
		out.append("%s %f %f %f" % [n, mm.x, mm.y, mm.z])
	FileAccess.open("/tmp/bake/juntas.txt", FileAccess.WRITE).store_string("\n".join(out))
	quit()
	return true
