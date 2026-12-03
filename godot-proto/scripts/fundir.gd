extends RefCounted
class_name Fundir
## Junta peças paradas montadas por código (caixas, cilindros, pedras do caminho...) em poucas malhas, uma por
## material. No renderizador Compatibilidade cada MeshInstance é uma chamada de desenho (e outra na sombra do sol):
## a aldeia tinha ~3000 por quadro. Fica de fora tudo o que pode mudar depois:
## - nós com script (pessoas, animais, fogueira...), nós com nome dado no código (o jogo acha por nome: "Pilha",
##   "Enfeites", "Luz", "Carga"...) e corpos que se mexem;
## - malhas com esqueleto, billboard, shader próprio (vento, água), alcance de visibilidade ou overlay.
## A malha juntada fica como filha do mesmo grupo (some/move junto com ele). A peça original perde só a malha:
## o nó continua (luzes e colisões penduradas nele não mudam).

static var _chaves := {}   # material -> assinatura (materiais iguais criados separado juntam também)
static var _repr := {}     # assinatura -> primeiro material com ela
static var _com_nome := false   # true = junta também nós com nome (cenas importadas: pedras, flores) — só onde nada é achado por nome

## Junta as peças de `raiz`. por_filho = cada filho direto vira um grupo (prédios que podem sumir/ser trocados).
static func estatico(raiz: Node3D, por_filho := false, com_nome := false) -> int:
	_com_nome = com_nome
	if raiz == null:
		return 0
	var antes := 0
	if por_filho:
		var soltas: Array = []
		for c in raiz.get_children():
			if c is MeshInstance3D and c.get_child_count() == 0 and _livre(c):
				soltas.append(c)
			elif c is Node3D and c.get_script() == null and not (c is CollisionObject3D and not (c is StaticBody3D)):
				antes += _grupo(c as Node3D, _coletar(c, []))
		antes += _grupo(raiz, soltas)
	else:
		antes += _grupo(raiz, _coletar(raiz, []))
	return antes

static func _coletar(no: Node, out: Array) -> Array:
	for c in no.get_children():
		if not _livre(c):
			continue
		if c is MeshInstance3D:
			out.append(c)
		_coletar(c, out)
	return out

## O nó pode ser juntado (e os filhos dele visitados)?
static func _livre(c: Node) -> bool:
	if c.get_script() != null:
		return false
	if c is CollisionObject3D and not (c is StaticBody3D):
		return false
	if c is Node3D and not (c as Node3D).visible:
		return false
	var nm := String(c.name)
	return _com_nome or nm.begins_with("@") or nm.rstrip("0123456789") == c.get_class()

static func _grupo(dono: Node3D, pecas: Array) -> int:
	var lotes := {}   # assinatura|sombra -> [material, sombra, [ [malha, superficie, xform] ]]
	var inv := dono.global_transform.affine_inverse()
	var usadas: Array = []
	for mi: MeshInstance3D in pecas:
		if mi.mesh == null or mi.skin != null or mi.material_overlay != null or mi.visibility_range_end > 0.0 or mi.mesh is ImmediateMesh:
			continue
		var ok := true
		var partes: Array = []
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if m == null or m is ShaderMaterial or (m is BaseMaterial3D and (m as BaseMaterial3D).billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED):
				ok = false
				break
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				ok = false
				break
			partes.append([s, m, mi.get_meta("orig_%d" % s, m)])   # orig = cor sem a tinta do nível (niveis.gd)
		if not ok or partes.is_empty():
			continue
		var xf := inv * mi.global_transform
		for p: Array in partes:
			var ch := _chave(p[1])
			var cho := _chave(p[2])
			var k := "%s|%s|%d" % [ch, cho, mi.cast_shadow]
			if not lotes.has(k):
				lotes[k] = [_repr[ch], mi.cast_shadow, [], _repr[cho]]
			(lotes[k][2] as Array).append([mi.mesh, p[0], xf])
		usadas.append(mi)
	if usadas.size() < 2:
		return 0
	for k: String in lotes:
		var l: Array = lotes[k]
		var st := SurfaceTool.new()
		for item: Array in l[2]:
			st.append_from(item[0], item[1], item[2])
		var am := st.commit()
		if am == null or am.get_surface_count() == 0:
			continue
		am.surface_set_material(0, l[0])
		var junto := MeshInstance3D.new()
		junto.name = "Junto"
		junto.mesh = am
		junto.cast_shadow = l[1]
		if l[3] != l[0]:
			junto.set_meta("orig_0", l[3])
		dono.add_child(junto)
	for mi: MeshInstance3D in usadas:
		mi.mesh = null
		mi.material_override = null
	return usadas.size()

## Assinatura do material: as propriedades salvas (cor, textura, rugosidade...). Materiais iguais = mesma chave.
static func _chave(m: Material) -> String:
	var id := m.get_instance_id()
	if _chaves.has(id):
		return _chaves[id]
	if m is BaseMaterial3D and (m as BaseMaterial3D).emission_enabled:   # brilho que o céu liga à noite: não troca a instância
		_chaves[id] = "id%d" % id
		_repr[_chaves[id]] = m
		return _chaves[id]
	var partes := PackedStringArray([m.get_class()])
	for p: Dictionary in m.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = m.get(p.name)
		if v is Resource:
			v = (v as Resource).get_instance_id()
		partes.append("%s=%s" % [p.name, v])
	var ch := "|".join(partes).sha1_text()
	_chaves[id] = ch
	if not _repr.has(ch):
		_repr[ch] = m
	return ch

## Personagem (aldeões e guardas): junta as peças de roupa com cor lisa (sem textura) numa malha só, com a cor
## de cada peça nas cores dos vértices e um esqueleto (Skin) único — a animação continua igual. Peças com
## textura (pele, olhos, cabelo, roupa de camponês) ficam como estão. ~15 chamadas de desenho viram ~4.
## Use depois de vestir/pintar o personagem (o que mudar a cor das peças depois não aparece mais).
static func personagem(m: Node3D) -> int:
	var sk := Fit.find_node_of(m, "Skeleton3D") as Skeleton3D
	if sk == null:
		return 0
	var pecas: Array = []
	for c in sk.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null or mi.skin == null or not (mi.mesh is ArrayMesh):
			continue
		if mi.transform != Transform3D.IDENTITY or mi.material_overlay != null:
			continue
		var lisa := true
		for s in mi.mesh.get_surface_count():
			var mt := mi.get_active_material(s) as StandardMaterial3D
			if mt == null or mt.albedo_texture != null or mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mt.emission_enabled or mt.normal_enabled:
				lisa = false
				break
			if (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or ((mi.mesh as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS):
				lisa = false
				break
		if lisa:
			pecas.append(mi)
	if pecas.size() < 2:
		return 0
	var vtx := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var cor := PackedColorArray()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var idx := PackedInt32Array()
	var skin := Skin.new()
	var bind_de := {}   # osso do esqueleto -> bind novo
	var rug := 0.0
	var n_sup := 0
	for mi: MeshInstance3D in pecas:
		var am := mi.mesh as ArrayMesh
		var sk_p := mi.skin
		for s in am.get_surface_count():
			var mt := mi.get_active_material(s) as StandardMaterial3D
			var a := am.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var base := vtx.size()
			vtx.append_array(v)
			var nn := PackedVector3Array()
			if a[Mesh.ARRAY_NORMAL] != null:
				nn = a[Mesh.ARRAY_NORMAL]
			if nn.size() != v.size():
				nn.resize(v.size())
			nor.append_array(nn)
			var tt := PackedVector2Array()
			if a[Mesh.ARRAY_TEX_UV] != null:
				tt = a[Mesh.ARRAY_TEX_UV]
			if tt.size() != v.size():
				tt.resize(v.size())
			uv.append_array(tt)
			var c := mt.albedo_color
			for i in v.size():
				cor.append(c)
			var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			for i in b.size():
				var j := b[i]
				var osso := sk_p.get_bind_bone(j) if j < sk_p.get_bind_count() else -1
				if osso < 0 and j < sk_p.get_bind_count():
					osso = sk.find_bone(sk_p.get_bind_name(j))
				if osso < 0:
					osso = 0
				if not bind_de.has(osso):
					bind_de[osso] = skin.get_bind_count()
					skin.add_bind(osso, sk_p.get_bind_pose(j) if j < sk_p.get_bind_count() else Transform3D.IDENTITY)
				ossos.append(bind_de[osso])
			pesos.append_array(w)
			var ii = a[Mesh.ARRAY_INDEX]
			if ii == null:
				for i in v.size():
					idx.append(base + i)
			else:
				for i: int in (ii as PackedInt32Array):
					idx.append(base + i)
			rug += mt.roughness
			n_sup += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vtx
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cor
	arr[Mesh.ARRAY_BONES] = ossos
	arr[Mesh.ARRAY_WEIGHTS] = pesos
	arr[Mesh.ARRAY_INDEX] = idx
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = rug / maxf(1.0, float(n_sup))
	nova.surface_set_material(0, mat)
	var junto := MeshInstance3D.new()
	junto.name = "RoupaJunta"
	junto.mesh = nova
	junto.skin = skin
	sk.add_child(junto)
	junto.skeleton = NodePath("..")
	for mi: MeshInstance3D in pecas:
		mi.visible = false
	return pecas.size()
