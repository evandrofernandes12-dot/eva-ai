class_name ProcMesh
extends RefCounted
## Fábrica de primitivas estilizadas (caixas, cilindros, esferas...) com materiais em cache.
## Todo visual do jogo passa por aqui: para trocar por modelos .glb reais, basta substituir
## o conteúdo de KartVisuals.build() / dos _build_visual() dos itens por instâncias de PackedScene.

static var _mat_cache: Dictionary = {}
static var _rbox_cache: Dictionary = {}
static var _prim_cache: Dictionary = {} # peças iguais usam a mesma malha


static func mat(color: Color, rough: float = 0.7, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s_%s_%s_%s" % [color.to_html(true), rough, metal, glow]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if color.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cache[key] = m
	return m


static func texture(file: String) -> Texture2D:
	return load("res://assets/textures/" + file) as Texture2D


## Material com foto de textura. `meters` = tamanho real que a foto cobre.
static func tex_mat(file: String, tint: Color, meters: float, rough: float = 0.9, metal: float = 0.0) -> StandardMaterial3D:
	if NetworkManager.is_headless():
		return mat(tint, rough, metal)
	var key: String = "tex_%s_%s_%s_%s_%s" % [file, tint.to_html(true), meters, rough, metal]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(file)
	m.albedo_color = tint
	m.uv1_scale = Vector3.ONE / meters
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.3
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


## Posição na textura (em metros), olhando de frente para a face.
static func box_uv(p: Vector3, n: Vector3) -> Vector2:
	var a: Vector3 = n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z)
	return Vector2(p.z, -p.y) if a.x > a.z else Vector2(p.x, -p.y)


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3, rot_deg: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.7, metal: float = 0.0, glow: float = 0.0) -> MeshInstance3D:
	var key: Array = ["box", size]
	var m: BoxMesh = _prim_cache.get(key) as BoxMesh
	if m == null:
		m = BoxMesh.new()
		m.size = size
		_prim_cache[key] = m
	return _add(parent, m, pos, rot_deg, mat(color, rough, metal, glow))


static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, top_radius: float = -1.0, rough: float = 0.7, metal: float = 0.0, glow: float = 0.0) -> MeshInstance3D:
	var key: Array = ["cyl", radius, height, top_radius]
	var m: CylinderMesh = _prim_cache.get(key) as CylinderMesh
	if m == null:
		m = CylinderMesh.new()
		m.bottom_radius = radius
		m.top_radius = radius if top_radius < 0.0 else top_radius
		m.height = height
		m.radial_segments = 20
		m.rings = 1
		_prim_cache[key] = m
	return _add(parent, m, pos, rot_deg, mat(color, rough, metal, glow))


static func sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, scale_v: Vector3 = Vector3.ONE, rough: float = 0.7, glow: float = 0.0) -> MeshInstance3D:
	var key: Array = ["sph", radius]
	var m: SphereMesh = _prim_cache.get(key) as SphereMesh
	if m == null:
		m = SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = 16
		m.rings = 8
		_prim_cache[key] = m
	var mi: MeshInstance3D = _add(parent, m, pos, Vector3.ZERO, mat(color, rough, 0.0, glow))
	mi.scale = scale_v
	return mi


static func capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key: Array = ["cap", radius, height]
	var m: CapsuleMesh = _prim_cache.get(key) as CapsuleMesh
	if m == null:
		m = CapsuleMesh.new()
		m.radius = radius
		m.height = height
		_prim_cache[key] = m
	return _add(parent, m, pos, rot_deg, mat(color))


static func torus(parent: Node3D, inner: float, outer: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, metal: float = 0.0) -> MeshInstance3D:
	var key: Array = ["tor", inner, outer]
	var m: TorusMesh = _prim_cache.get(key) as TorusMesh
	if m == null:
		m = TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 24
		m.ring_segments = 12
		_prim_cache[key] = m
	return _add(parent, m, pos, rot_deg, mat(color, 0.4, metal))


## Caixa com cantos arredondados (mesma assinatura de box + raio opcional).
## radius < 0 = automático (25% da menor dimensão).
static func rbox(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.7, metal: float = 0.0, glow: float = 0.0, radius: float = -1.0) -> MeshInstance3D:
	var r: float = radius if radius >= 0.0 else minf(size.x, minf(size.y, size.z)) * 0.25
	return _add(parent, rounded_box_mesh(size, r), pos, rot_deg, mat(color, rough, metal, glow))


## Gera (e guarda em cache) a malha: cubo subdividido com bordas projetadas numa esfera de raio r.
static func rounded_box_mesh(size: Vector3, radius: float) -> ArrayMesh:
	var key: String = "%s_%s" % [size, radius]
	if _rbox_cache.has(key):
		return _rbox_cache[key] as ArrayMesh
	var h: Vector3 = size * 0.5
	var r: float = clampf(radius, 0.001, minf(h.x, minf(h.y, h.z)) * 0.95)
	var inner: Vector3 = h - Vector3(r, r, r)
	var faces: Array[Array] = [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hn: float = absf(n.dot(h))
		var su: PackedFloat32Array = _rbox_samples(absf(u.dot(h)), r)
		var sv: PackedFloat32Array = _rbox_samples(absf(v.dot(h)), r)
		for i in su.size() - 1:
			for j in sv.size() - 1:
				var q: Array[Vector3] = [
					n * hn + u * su[i] + v * sv[j], n * hn + u * su[i + 1] + v * sv[j],
					n * hn + u * su[i + 1] + v * sv[j + 1], n * hn + u * su[i] + v * sv[j + 1],
				]
				_rbox_tri(st, q[0], q[1], q[2], inner, r, n)
				_rbox_tri(st, q[0], q[2], q[3], inner, r, n)
	var arrays: Array = st.commit_to_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta("flat", _flatten(arrays)) # evita reler a malha da placa de vídeo (lento)
	_rbox_cache[key] = mesh
	return mesh


static func _rbox_samples(half: float, r: float) -> PackedFloat32Array:
	var inner: float = half - r
	var out := PackedFloat32Array()
	var k: int = 2
	for i in k + 1:
		out.append(-inner - r * cos(float(i) / float(k) * PI * 0.5))
	for i in range(k, -1, -1):
		out.append(inner + r * cos(float(i) / float(k) * PI * 0.5))
	return out


static func _rbox_point(p: Vector3, inner: Vector3, r: float) -> Array[Vector3]:
	var c: Vector3 = p.clamp(-inner, inner)
	var d: Vector3 = p - c
	var nrm: Vector3 = d.normalized() if d.length() > 0.00001 else Vector3.UP
	return [c + nrm * r, nrm]


static func _rbox_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inner: Vector3, r: float, face_n: Vector3) -> void:
	var pa: Array[Vector3] = _rbox_point(a, inner, r)
	var pb: Array[Vector3] = _rbox_point(b, inner, r)
	var pc: Array[Vector3] = _rbox_point(c, inner, r)
	var cr: Vector3 = (pb[0] - pa[0]).cross(pc[0] - pa[0])
	if cr.length_squared() < 0.0000001:
		return # triângulo degenerado
	# Godot: face da frente em sentido horário vista de fora (normal da mão direita aponta para dentro)
	if cr.dot(face_n) > 0.0:
		var tmp: Array[Vector3] = pb
		pb = pc
		pc = tmp
	for pt in [pa, pb, pc]:
		st.set_normal(pt[1] as Vector3)
		st.add_vertex(pt[0] as Vector3)


## Junta todas as malhas estáticas abaixo de `group` em uma malha por material.
## O navegador (WebGL) aguenta bem menos objetos que o PC: com centenas de peças soltas a cena some.
## Nós marcados com set_meta("merge_group", true) (outros grupos animados) e os de `skip` ficam de fora.
static func merge_meshes(group: Node3D, skip: Array = []) -> void:
	var found: Array[MeshInstance3D] = []
	_collect_meshes(group, group, skip, found)
	if found.size() < 2:
		return
	var by_mat: Dictionary = {} # material -> peças
	for mi in found:
		if mi.mesh != null:
			if not by_mat.has(mi.material_override):
				by_mat[mi.material_override] = []
			by_mat[mi.material_override].append(mi)
	for key in by_mat:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var std: StandardMaterial3D = key as StandardMaterial3D
		var textured: bool = std != null and std.albedo_texture != null
		for mi: MeshInstance3D in by_mat[key]:
			var xf: Transform3D = _relative_xform(mi, group)
			var flat: Array = _flat_geometry(mi.mesh)
			verts.append_array(xf * (flat[0] as PackedVector3Array))
			normals.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (flat[1] as PackedVector3Array))
			if textured:
				uvs.append_array(_flat_uv(mi, flat))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		if textured:
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var merged := MeshInstance3D.new()
		merged.name = "Merged"
		merged.mesh = mesh
		merged.material_override = key as Material
		group.add_child(merged)
	for mi in found:
		mi.get_parent().remove_child(mi)
		mi.queue_free()


## Textura "colada" em cada peça, em metros (a escala do nó conta: um morro repete mais a foto).
static func _flat_uv(mi: MeshInstance3D, flat: Array) -> PackedVector2Array:
	var s: Vector3 = mi.scale
	if not mi.mesh.has_meta("uvs"):
		mi.mesh.set_meta("uvs", {}) # escala -> posições na textura
	var cache: Dictionary = mi.mesh.get_meta("uvs")
	if cache.has(s):
		return cache[s] as PackedVector2Array
	var v: PackedVector3Array = flat[0]
	var n: PackedVector3Array = flat[1]
	var out := PackedVector2Array()
	out.resize(v.size())
	for i in range(0, v.size() - 2, 3):
		var face: Vector3 = n[i] + n[i + 1] + n[i + 2]
		for k in 3:
			out[i + k] = box_uv(v[i + k] * s, face)
	cache[s] = out
	return out


static func _collect_meshes(node: Node, group: Node3D, skip: Array, found: Array[MeshInstance3D]) -> void:
	for c in node.get_children():
		if skip.has(c):
			continue
		if c != group and c.has_meta("merge_group"):
			continue
		if c is MeshInstance3D:
			found.append(c as MeshInstance3D)
		elif c is Node3D and not (c is VisualInstance3D):
			_collect_meshes(c, group, skip, found)


static func _relative_xform(mi: Node3D, group: Node3D) -> Transform3D:
	var xf: Transform3D = mi.transform
	var p: Node = mi.get_parent()
	while p != null and p != group:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## [vértices, normais] da malha, triângulo por triângulo. Calculado uma vez por malha.
static func _flat_geometry(mesh: Mesh) -> Array:
	if not mesh.has_meta("flat"):
		var arrays: Array = (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)
		mesh.set_meta("flat", _flatten(arrays))
	return mesh.get_meta("flat") as Array


static func _flatten(arrays: Array) -> Array:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] == null:
		return [v, n]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if index.is_empty():
		return [v, n]
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	out_v.resize(index.size())
	out_n.resize(index.size())
	for i in index.size():
		out_v[i] = v[index[i]]
		out_n[i] = n[index[i]]
	return [out_v, out_n]
