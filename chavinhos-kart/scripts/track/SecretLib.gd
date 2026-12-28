class_name SecretLib
extends RefCounted
## Modelos das pistas secretas, do portal e dos troféus. No navegador cada pista vem em um pacote
## separado (secreta-<id>.pck), baixado em segundo plano: assim o jogo não demora mais para abrir.
## Os .glb não levam fotos: o NOME de cada material diz o que usar (ver _material).

const DIR: String = "res://assets/secretas/"

static var _state: Dictionary = {}   # id -> "baixando" | "ok" | "falhou"
static var _mats: Dictionary = {}
static var _kits: Dictionary = {}    # arquivo -> raiz com os moldes


static func has(id: String) -> bool:
	return ResourceLoader.exists(DIR + id + ".glb")


## Começa a baixar o pacote da pista (sem esperar).
static func fetch(id: String) -> void:
	if id == "" or NetworkManager.is_headless() or has(id) or _state.get(id, "") in ["baixando", "ok"]:
		return
	if not NetworkManager.is_web():
		return
	_state[id] = "baixando"
	var req := HTTPRequest.new()
	req.use_threads = false
	req.accept_gzip = false
	req.download_chunk_size = 1048576
	Global.add_child(req)
	var tmp: String = "/tmp/secreta-%s.pck" % id
	req.download_file = tmp
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code == 200 and ProjectSettings.load_resource_pack(tmp)
		_state[id] = "ok" if ok else "falhou"
		print("SECRETA %s: %s (%d, %d)" % [id, _state[id], result, code])
		req.queue_free())
	var base: String = str(JavaScriptBridge.eval("location.href.split(/[?#]/)[0].replace(/[^\\/]*$/, '')", true))
	var ver: String = str(JavaScriptBridge.eval("document.scripts.length ? Array.from(document.scripts).map(function (s) { return s.src; }).filter(function (s) { return s.indexOf('index-') >= 0; })[0] || '' : ''", true))
	if req.request("%ssecreta-%s.pck?v=%s" % [base, id, ver.get_file().get_basename()]) != OK:
		_state[id] = "falhou"
		req.queue_free()


## Espera o pacote (até `limit` segundos). Se não vier, a corrida acontece com o cenário simples.
static func ensure(id: String, limit: float) -> bool:
	if NetworkManager.is_headless() or has(id):
		return true
	var tree: SceneTree = Global.get_tree()
	var began: int = Time.get_ticks_msec()
	var tries: int = 0
	while not has(id) and Time.get_ticks_msec() - began < int(limit * 1000.0):
		if str(_state.get(id, "")) in ["", "falhou"] and tries < 3:
			tries += 1
			_state.erase(id)
			fetch(id)
		await tree.process_frame
	return has(id)


static func image(name: String) -> Texture2D:
	var p: String = DIR + name + ".jpg"
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Cenário fixo da pista, pronto para usar.
static func scene(id: String) -> Node3D:
	var p: String = DIR + id + ".glb"
	if NetworkManager.is_headless() or not ResourceLoader.exists(p):
		return null
	var root: Node3D = (load(p) as PackedScene).instantiate() as Node3D
	dress(root)
	return root


## Cópia de um modelo guardado em um arquivo de moldes ("castelo_moldes", "portal", "trofeus").
static func model(file: String, key: String) -> Node3D:
	if NetworkManager.is_headless():
		return null
	if not _kits.has(file) or not is_instance_valid(_kits[file]):
		var p: String = DIR + file + ".glb"
		if not ResourceLoader.exists(p):
			return null
		var root: Node3D = (load(p) as PackedScene).instantiate() as Node3D
		dress(root)
		_kits[file] = root
	var src: Node = (_kits[file] as Node).find_child(key, true, false)
	return (src.duplicate() as Node3D) if src != null else null


## Solta a memória dos moldes (cada pista tem os seus).
static func forget(file: String) -> void:
	if _kits.has(file):
		if is_instance_valid(_kits[file]):
			(_kits[file] as Node).free()
		_kits.erase(file)


static func dress(node: Node) -> void:
	for c in node.get_children():
		dress(c)
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var glows: bool = true
	for i in mi.mesh.get_surface_count():
		var old: BaseMaterial3D = mi.mesh.surface_get_material(i) as BaseMaterial3D
		if old == null:
			continue
		var fresh: Material = _material(old)
		mi.set_surface_override_material(i, fresh)
		glows = glows and (fresh as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	if glows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _material(old: BaseMaterial3D) -> Material:
	var tag: String = old.resource_name
	if tag != "" and _mats.has(tag):
		return _mats[tag] as Material
	var m: StandardMaterial3D
	if tag.begins_with("gl_"): # neon: gl_<cor>_<força>_<alfa>
		var p: PackedStringArray = tag.split("_")
		m = neon(Color.html(p[1]), float(p[2]), float(p[3]))
	elif tag == "glvc":
		m = neon(Color.WHITE, 1.25, 1.0)
		m.vertex_color_use_as_albedo = true
	elif tag.begins_with("tx_"): # foto do jogo: tx_<arquivo.jpg>_<cor>_<metros>
		var cut: int = tag.find(".jpg_") + 4
		var rest: PackedStringArray = tag.substr(cut + 1).split("_")
		m = photo("res://assets/textures/" + tag.substr(3, cut - 3), hex(int(rest[0])))
	elif tag.begins_with("im_"): # imagem própria da pista
		m = photo(DIR + tag.substr(3) + ".jpg", Color.WHITE)
		m.uv1_scale = Vector3(1, -1, 1) # nos .glb a imagem fica de cabeça para baixo
		m.uv1_offset = Vector3(0, 1, 0)
		if tag in ["im_brinq_janela", "im_video_grade", "im_video_placa", "im_item_portal"]:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif tag in ["vc", "vcl", "cristal"]:
		m = StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8 if tag == "vc" else 0.25
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if tag == "cristal":
			m.emission_enabled = true
			m.emission = hex(0x802008)
	else:
		m = old.duplicate() as StandardMaterial3D
		if m == null:
			return old
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tag != "":
		_mats[tag] = m
	return m


static func hex(c: int) -> Color:
	return Color.hex((c << 8) | 0xff)


static func neon(c: Color, power: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lin: Color = c.srgb_to_linear()
	lin = Color(lin.r * power, lin.g * power, lin.b * power).linear_to_srgb()
	m.albedo_color = Color(lin.r, lin.g, lin.b, alpha)
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func photo(path: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path) as Texture2D
	m.albedo_color = tint
	m.roughness = 0.9
	m.metallic_specular = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Procura uma peça animada pelo começo do nome (o importador numera nomes repetidos: asa0 -> asa02).
static func part(node: Node, key: String) -> Node3D:
	if node == null:
		return null
	for c in node.get_children():
		if str(c.name).begins_with(key) and c is Node3D and not str(c.name).trim_prefix(key).contains("_"):
			return c as Node3D
		var deep: Node3D = part(c, key)
		if deep != null:
			return deep
	return null
