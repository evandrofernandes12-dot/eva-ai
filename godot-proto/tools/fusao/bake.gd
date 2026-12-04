extends SceneTree
# Gera models/fusao/lobo_pele.res (malha com ossos/pesos) + lobo_skin.tres (binds pelo nome do osso).
const S := 0.986
const OFF := Vector3(0.0, -1.0, 0.04)
const OSSOS := ["pelvis","spine_01","spine_02","spine_03","neck_01","Head","clavicle_l","upperarm_l","lowerarm_l","hand_l","clavicle_r","upperarm_r","lowerarm_r","hand_r","thigh_l","calf_l","foot_l","ball_l","thigh_r","calf_r","foot_r","ball_r"]
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 3:
		return false
	var m: Node3D = load("res://models/herois/A1.gltf").instantiate()
	root.add_child(m)
	var sk := Fit.find_node_of(m, "Skeleton3D") as Skeleton3D
	sk.reset_bone_poses()
	var pz = load("/tmp/bake/pose.gd").new()
	pz.posar(sk, (load("/tmp/bake/params.gd") as GDScript).new().P)
	# segmentos: origem do osso -> origem do filho (ou ponta estimada)
	var idx := []
	var a := []
	var b := []
	for n: String in OSSOS:
		var i := sk.find_bone(n)
		if i < 0:
			print("sem osso ", n)
			continue
		var o := sk.get_bone_global_pose(i).origin
		var fim := o
		for c in sk.get_bone_children(i):
			if OSSOS.has(sk.get_bone_name(c)):
				fim = sk.get_bone_global_pose(c).origin
				break
		if fim == o:   # ponta: Head sobe 0.2, mãos 0.1 na direção do antebraço, ball 0.06 à frente
			match n:
				"Head": fim = o + Vector3(0, 0.25, 0.05)
				"hand_l", "hand_r":
					var p := sk.get_bone_global_pose(sk.get_bone_parent(i)).origin
					fim = o + (o - p).normalized() * 0.12
				_: fim = o + Vector3(0, 0, 0.07)
		idx.append(i)
		a.append(o)
		b.append(fim)
	var malha: Mesh = (load("res://models/fusao/lobo_corpo.glb").instantiate().get_child(0) as MeshInstance3D).mesh
	var arr := malha.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if ix.is_empty():
		for q in vs.size(): ix.append(q)
	var soma := {}   # normal suave: soma as normais das faces por posição
	for f in range(0, ix.size(), 3):
		var fn := (vs[ix[f + 2]] - vs[ix[f]]).cross(vs[ix[f + 1]] - vs[ix[f]])
		for q in 3:
			var key := Vector3i((vs[ix[f + q]] * 2000.0).round())
			soma[key] = soma.get(key, Vector3.ZERO) + fn
	var ns := PackedVector3Array()
	for q in vs.size():
		ns.append((soma[Vector3i((vs[q] * 2000.0).round())] as Vector3).normalized())
	print("idx ", ix.size(), " v ", vs.size())
	var novos := PackedVector3Array()
	var nn := PackedVector3Array()
	var bones := PackedInt32Array()
	var ws := PackedFloat32Array()
	var corpo := ["pelvis","spine_01","spine_02","spine_03","neck_01","clavicle_l","clavicle_r"]
	for k in vs.size():
		var p: Vector3 = (vs[k] - OFF) * S
		novos.append(p)
		nn.append(ns[k] if ns.size() > 0 else Vector3.UP)
		var costas := (vs[k].z < -0.13 and vs[k].y > -0.15) or vs[k].z < -0.17 or (vs[k].x > 0.17 and vs[k].y > 0.5)   # aljava, rabo de pelo: só tronco
		var melhor := [[1e9, 0], [1e9, 0]]
		for j in a.size():
			var nome: String = OSSOS[OSSOS.find(sk.get_bone_name(idx[j]))]
			if costas and not corpo.has(nome):
				continue
			var d := _dist(p, a[j], b[j])
			if nome.contains("arm") or nome.contains("hand"):
				d *= 1.25
			if d < melhor[0][0]:
				melhor[1] = melhor[0]
				melhor[0] = [d, j]
			elif d < melhor[1][0]:
				melhor[1] = [d, j]
		var d0: float = max(melhor[0][0], 0.005)
		var d1: float = max(melhor[1][0], 0.005)
		var w0 := 1.0 / (d0 * d0)
		var w1 := 1.0 / (d1 * d1)
		if d1 > d0 * 2.0:
			w1 = 0.0
		var t := w0 + w1
		bones.append_array([melhor[0][1], melhor[1][1], 0, 0])
		ws.append_array([w0 / t, w1 / t, 0.0, 0.0])
	arr[Mesh.ARRAY_VERTEX] = novos
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = ws
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, malha.surface_get_material(0))
	var skin := Skin.new()
	for j in idx.size():
		skin.add_named_bind(sk.get_bone_name(idx[j]), sk.get_bone_global_pose(idx[j]).affine_inverse())
	# arco: malha no espaço do arco (punho na origem, pontas no eixo Y com 1 m, corda no lado -X), mesmo material
	var fr: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/gen2/arco_frame.json"))
	var g := Vector3(fr.grip[0], fr.grip[1], fr.grip[2])
	var ex := Vector3(fr.X[0], fr.X[1], fr.X[2])
	var ey := Vector3(fr.Y[0], fr.Y[1], fr.Y[2])
	var ez := Vector3(fr.Z[0], fr.Z[1], fr.Z[2])
	var L: float = fr.L
	var bm: Mesh = (load("res://models/fusao/lobo_arco.glb").instantiate().get_child(0) as MeshInstance3D).mesh
	var ba := bm.surface_get_arrays(0)
	var bv0: PackedVector3Array = ba[Mesh.ARRAY_VERTEX]
	var buv0: PackedVector2Array = ba[Mesh.ARRAY_TEX_UV]
	var bix = ba[Mesh.ARRAY_INDEX]
	var bv := PackedVector3Array()
	var buv := PackedVector2Array()
	if bix == null:
		bv = bv0
		buv = buv0
	else:
		for q in (bix as PackedInt32Array):
			bv.append(bv0[q])
			buv.append(buv0[q])
	print("arco idx ", 0 if bix == null else (bix as PackedInt32Array).size(), " v ", bv0.size())
	ba = []
	ba.resize(Mesh.ARRAY_MAX)
	ba[Mesh.ARRAY_TEX_UV] = buv
	var bsoma := {}
	for f in range(0, bv.size(), 3):
		var fn := (bv[f + 2] - bv[f]).cross(bv[f + 1] - bv[f])
		for q in 3:
			var key := Vector3i((bv[f + q] * 2000.0).round())
			bsoma[key] = bsoma.get(key, Vector3.ZERO) + fn
	var bn := PackedVector3Array()
	var bl := PackedVector3Array()
	for q in bv.size():
		var d := bv[q] - g
		bl.append(Vector3(d.dot(ex), d.dot(ey), d.dot(ez)) / L)
		var nw := (bsoma[Vector3i((bv[q] * 2000.0).round())] as Vector3).normalized()
		bn.append(Vector3(nw.dot(ex), nw.dot(ey), nw.dot(ez)).normalized())
	ba[Mesh.ARRAY_VERTEX] = bl
	ba[Mesh.ARRAY_NORMAL] = bn
	ba[Mesh.ARRAY_TANGENT] = null
	ba[Mesh.ARRAY_INDEX] = null
	var bam := ArrayMesh.new()
	bam.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ba)
	bam.surface_set_material(0, malha.surface_get_material(0))
	print("arco ", ResourceSaver.save(bam, "res://models/fusao/lobo_arco.res"))
	print(ResourceSaver.save(am, "res://models/fusao/lobo_pele.res"), " ", ResourceSaver.save(skin, "res://models/fusao/lobo_skin.tres"), " verts ", novos.size())
	quit()
	return true
func _dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)
