extends SceneTree
## Corta a cabeça dos pets (lobo, urso) pelos pesos dos ossos e salva como malha rígida centrada.
const CAB := {"lobo": "Kopf_002_014", "urso": "RigHead_021"}
func _desc(sk: Skeleton3D, raiz: int) -> Dictionary:
	var d := {raiz: true}
	var mudou := true
	while mudou:
		mudou = false
		for i in sk.get_bone_count():
			if not d.has(i) and d.has(sk.get_bone_parent(i)):
				d[i] = true
				mudou = true
	return d
var _n := 0
var _ms := {}
func _initialize() -> void:
	for t in CAB:
		_ms[t] = (load("res://models/pets/%s.glb" % t) as PackedScene).instantiate()
		root.add_child(_ms[t])
func _process(_d: float) -> bool:
	_n += 1
	if _n < 3:
		return false
	for t in CAB:
		var m: Node3D = _ms[t]
		var am := ArrayMesh.new()
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := -lo
		var surfs := []
		for n in m.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var sk := mi.get_node(mi.skeleton) as Skeleton3D
			var skin := mi.skin
			var set := _desc(sk, sk.find_bone(CAB[t]))
			var xf := sk.global_transform
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var nb := bo.size() / v.size()
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				if idx.is_empty():
					idx = PackedInt32Array(range(v.size()))
				var pv := PackedVector3Array()
				var pn := PackedVector3Array()
				var dom := PackedInt32Array()
				for i in v.size():
					var p := Vector3.ZERO
					var q := Vector3.ZERO
					var best := -1.0
					var bd := -1
					for k in nb:
						var w := we[i * nb + k]
						if w <= 0.0:
							continue
						var bi := bo[i * nb + k]
						var bone := skin.get_bind_bone(bi) if skin.get_bind_bone(bi) >= 0 else sk.find_bone(skin.get_bind_name(bi))
						var tr := xf * sk.get_bone_global_rest(bone) * skin.get_bind_pose(bi)
						p += tr * v[i] * w
						q += tr.basis * nr[i] * w
						if w > best:
							best = w
							bd = bone
					pv.append(p)
					pn.append(q.normalized())
					dom.append(bd)
				var nv := PackedVector3Array()
				var nn := PackedVector3Array()
				var nu := PackedVector2Array()
				for f in range(0, idx.size(), 3):
					var c := 0
					for e in 3:
						if set.has(dom[idx[f + e]]):
							c += 1
					if c >= 2:
						for e in 3:
							var j := idx[f + e]
							nv.append(pv[j])
							nn.append(pn[j])
							nu.append(uv[j] if not uv.is_empty() else Vector2.ZERO)
							lo = lo.min(pv[j])
							hi = hi.max(pv[j])
				if nv.size() > 0:
					surfs.append([nv, nn, nu, mi.get_active_material(s)])
		var cen := (lo + hi) * 0.5
		var tam := (hi - lo)
		for sf in surfs:
			var nv: PackedVector3Array = sf[0]
			for i in nv.size():
				nv[i] = (nv[i] - cen) / tam.z   # comprimento (frente-trás) = 1
			var ar := []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX] = nv
			ar[Mesh.ARRAY_NORMAL] = sf[1]
			ar[Mesh.ARRAY_TEX_UV] = sf[2]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			am.surface_set_material(am.get_surface_count() - 1, sf[3])
		print(t, " tam ", tam, " surfs ", am.get_surface_count())
		ResourceSaver.save(am, "res://models/fusao/cabeca_%s.res" % t)
	quit()
	return false
