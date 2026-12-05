extends SceneTree
# Peças rígidas da fusão: vértices passados para o espaço do osso (pose de descanso do herói).
const S := 0.986
const OFF := Vector3(0.0, -0.9, 0.04)   # peças 10 cm abaixo do encaixe do corpo inteiro: o herói tem ombros mais baixos
const PECAS := {"lobo_capacete": "Head", "lobo_manto": "spine_03"}
const DESLOCA := {"lobo_manto": Vector3(0, 0, 0.07)}   # peitoral um pouco à frente (fica por cima da túnica do herói)
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 3:
		return false
	var m: Node3D = load("res://models/herois/A1.gltf").instantiate()
	root.add_child(m)
	var sk := Fit.find_node_of(m, "Skeleton3D") as Skeleton3D
	sk.reset_bone_poses()
	var mat: Material = null
	for nome: String in PECAS:
		var osso: String = PECAS[nome]
		var inv := sk.get_bone_global_rest(sk.find_bone(osso)).affine_inverse()
		var src: Mesh = (load("res://models/fusao/%s.glb" % nome).instantiate().get_child(0) as MeshInstance3D).mesh
		var a := src.surface_get_arrays(0)
		var v0: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv0: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var ix = a[Mesh.ARRAY_INDEX]
		var vs := PackedVector3Array()
		var uv := PackedVector2Array()
		if ix == null:
			vs = v0
			uv = uv0
		else:
			for q in (ix as PackedInt32Array):
				vs.append(v0[q])
				uv.append(uv0[q])
		var soma := {}
		for f in range(0, vs.size(), 3):
			var fn := (vs[f + 2] - vs[f]).cross(vs[f + 1] - vs[f])
			for q in 3:
				var key := Vector3i((vs[f + q] * 2000.0).round())
				soma[key] = soma.get(key, Vector3.ZERO) + fn
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		for q in vs.size():
			nv.append(inv * ((vs[q] - OFF) * S + DESLOCA.get(nome, Vector3.ZERO)))
			nn.append((inv.basis * (soma[Vector3i((vs[q] * 2000.0).round())] as Vector3)).normalized())
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = nv
		b[Mesh.ARRAY_NORMAL] = nn
		b[Mesh.ARRAY_TEX_UV] = uv
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		if mat == null:
			mat = (src.surface_get_material(0) as StandardMaterial3D).duplicate()
			(mat as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED   # vê-se por dentro da gola: os dois lados
		am.surface_set_material(0, mat)   # uma textura só para as duas peças
		print(nome, " ", ResourceSaver.save(am, "res://models/fusao/%s.res" % nome), " ", vs.size())
	var arco: ArrayMesh = load("res://models/fusao/lobo_arco.res")   # o arco usa material próprio (fusao.gd)
	pass
	ResourceSaver.save(arco, "res://models/fusao/lobo_arco.res")
	quit()
	return true
