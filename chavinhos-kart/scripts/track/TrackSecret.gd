class_name TrackSecret
extends TrackBase
## Pista secreta (as 8 usam este mesmo código). O traçado e os perigos vêm de SecretTracks; o cenário,
## dos .glb feitos em tools/cenarios. O servidor monta só a física, sem carregar nenhum modelo.

## Pistas claras precisam de menos luz na "câmera" para as cores não lavarem.
const EXPOSURE: Dictionary = {"submersa": 0.66, "doces": 0.72, "brinquedos": 0.68, "dinos": 0.9, "videogame": 0.92}

var id: String = "castelo"
var data: Dictionary = {}
var life: SecretLife
var _floor_mat: StandardMaterial3D
var _side_mat: StandardMaterial3D


static func make(track_id: String) -> TrackSecret:
	var t := TrackSecret.new()
	t.id = track_id if SecretTracks.DATA.has(track_id) else "castelo"
	t.name = "Track"
	return t


func _init_theme() -> void:
	data = SecretTracks.DATA[id]
	road_half_width = float(data["meia"])
	wall_offset = float(data["muro"])
	gravity = float(data["gravidade"])
	track_title = str(data["nome"])
	offroad_factor = 0.62
	wall_height = 1.0
	var zebra: Array = data["zebra"]
	curb_colors = [SecretLib.hex(int(zebra[0])), SecretLib.hex(int(zebra[1]))]
	curb_glow = float(zebra[2])
	line_color = SecretLib.hex(int(data["linha"]))
	gate_color = SecretLib.hex(int(data["portico"]))
	wall_colors = [SecretLib.hex(int((data["muroJeito"] as Dictionary)["cores"][0]))]
	dust_color = SecretLib.hex(int(data["poeira"])) if data.has("poeira") else Color(0.5, 0.9, 1.0, 0.6)
	dust_color.a = 0.8


func _make_centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var flat: Array = data["pontos"]
	for i in flat.size() / 2:
		pts.append(Vector3(float(flat[i * 2]), 0.0, float(flat[i * 2 + 1])))
	return pts


func _ready() -> void:
	_init_theme()
	KartVisuals.dust_color = dust_color
	path = TrackPath.new(_make_centerline(), road_half_width)
	path.gravity = gravity
	path.wall_limit = wall_offset
	path.clock = -3.0
	for r in data["rampas"]:
		path.ramps.append(float(r))
	for p: Array in data["turbos"]:
		path.pads.append({"d": float(p[0]), "lat": float(p[1])})
	item_box_dists.clear()
	for b in data["caixas"]:
		path.box_dists.append(float(b))
		item_box_dists.append(float(b) / path.length)
	path.hazards = data["perigos"]
	_build_ground()
	_build_walls()
	if not NetworkManager.is_headless():
		_make_materials()
	_build_ramps()
	_build_item_boxes()
	_compute_grid()
	if NetworkManager.is_headless():
		return
	_build_environment()
	_build_road()
	_build_pads()
	_build_start_line()
	ProcMesh.merge_meshes(get_node("StartLine") as Node3D)
	var look: Node3D = SecretLib.scene(id)
	if look != null:
		add_child(look)
	life = SecretLife.new()
	life.track = self
	add_child(life)
	PhotoCam.attach(self)


func _exit_tree() -> void:
	SecretLib.forget(id + "_moldes")


func _make_materials() -> void:
	var p: Dictionary = data["piso"]
	if str(p.get("img", "")) != "":
		_floor_mat = SecretLib.photo(SecretLib.DIR + str(p["img"]) + ".jpg", Color.WHITE)
	else:
		_floor_mat = SecretLib.photo("res://assets/textures/" + str(p["tex"]), SecretLib.hex(int(p["cor"])))
	_floor_mat.roughness = 0.8
	if p.has("luz") and _floor_mat.albedo_texture != null: # pista que brilha no escuro
		_floor_mat.emission_enabled = true
		_floor_mat.emission = Color.BLACK
		_floor_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		_floor_mat.emission_texture = _floor_mat.albedo_texture
		_floor_mat.emission_energy_multiplier = float(p["luz"])
	var w: Dictionary = data["muroJeito"]
	_side_mat = _wall_mat(int(w["cores"][0]))


func _wall_mat(color: int) -> StandardMaterial3D:
	var w: Dictionary = data["muroJeito"]
	var tint: Color = SecretLib.hex(color)
	var m: StandardMaterial3D
	if str(w["tex"]) != "":
		m = SecretLib.photo("res://assets/textures/" + str(w["tex"]), tint)
		m.uv1_scale = Vector3.ONE / 4.0
	else:
		m = StandardMaterial3D.new()
		m.albedo_color = tint
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.35 if w.has("liso") else 0.85
	return m


# ---------- ambiente

func _build_environment() -> void:
	var l: Dictionary = data["luz"]
	var env := Environment.new()
	var photo: Texture2D = SecretLib.image(id + "_ceu")
	if photo != null:
		var sm := PanoramaSkyMaterial.new()
		sm.panorama = photo
		var sky := Sky.new()
		sky.radiance_size = Sky.RADIANCE_SIZE_128
		sky.sky_material = sm
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.sky_rotation = Vector3(0, PI, 0) # o centro da imagem fica em -Z
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = SecretLib.hex(int(l["nev"]))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = SecretLib.hex(int(l["amb"]))
	env.ambient_light_energy = float(l["ambE"]) * 0.78
	env.fog_enabled = true
	env.fog_light_color = SecretLib.hex(int(l["nev"]))
	env.fog_density = float(l["nevD"]) * 0.6
	env.fog_sky_affect = 0.0
	polish(env)
	env.tonemap_exposure = float(EXPOSURE.get(id, 1.0))
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	var dir: Array = l["dir"]
	add_child(sun)
	sun.look_at_from_position(Vector3(float(dir[0]), float(dir[1]), float(dir[2])), Vector3.ZERO, Vector3.UP)
	sun.light_color = SecretLib.hex(int(l["cor"]))
	sun.light_energy = float(l["e"]) * 0.66
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0


# ---------- chão, piso e muros

## Só a colisão: o chão que se vê está no cenário. Nos buracos quem cai é o kart (KartController).
func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200.0, 2.0, 1200.0)
	shape.shape = box
	shape.position = Vector3(0, -1.0, 0)
	body.add_child(shape)
	if NetworkManager.is_headless() or not data.has("lava"):
		return
	var lava := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	lava.mesh = plane
	lava.position.y = float(data["lava"])
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/lava.gdshader") as Shader
	lava.material_override = m
	add_child(lava)


## Trechos com piso: a volta toda, menos onde há buracos (lá o piso são as peças que somem).
func _solid_spans() -> Array[Vector2]:
	var holes: Array[Vector2] = []
	for h: Dictionary in path.hazards:
		if str(h["ef"]) != "buraco":
			continue
		var a: float = float(h["d"])
		var b: float = a + float(h["len"])
		if not holes.is_empty() and a <= holes[holes.size() - 1].y + 1.0:
			holes[holes.size() - 1] = Vector2(minf(a, holes[holes.size() - 1].x), maxf(b, holes[holes.size() - 1].y))
		else:
			holes.append(Vector2(a, b))
	holes.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x)
	var out: Array[Vector2] = []
	var from: float = 0.0
	for h in holes:
		if h.x > from:
			out.append(Vector2(from, h.x))
		from = maxf(from, h.y)
	out.append(Vector2(from, path.length))
	return out


## Faixa que acompanha a pista. `profile` = pontos (lateral, altura) do corte transversal.
func _strip(profile: Array[Vector2], from: float, to: float, step: float, meters: float, st: SurfaceTool) -> void:
	var u := PackedFloat32Array([0.0])
	for i in range(1, profile.size()):
		u.append(u[i - 1] + profile[i].distance_to(profile[i - 1]))
	var n: int = maxi(ceili((to - from) / step), 1)
	for i in n:
		var d0: float = lerpf(from, to, float(i) / float(n))
		var d1: float = lerpf(from, to, float(i + 1) / float(n))
		var p0: Vector3 = path.point_at(d0)
		var p1: Vector3 = path.point_at(d1)
		var r0: Vector3 = path.right_at(d0)
		var r1: Vector3 = path.right_at(d1)
		for k in profile.size() - 1:
			var a: Vector2 = profile[k]
			var b: Vector2 = profile[k + 1]
			var side := Vector2(-(b.y - a.y), b.x - a.x).normalized() # normal no corte
			if side.y < -0.01 or (absf(side.y) < 0.01 and side.x * (a.x + b.x) > 0.0 and k == 0):
				side = -side
			var normal: Vector3 = (r0 * side.x + Vector3.UP * side.y).normalized()
			_quad(st, p0 + r0 * a.x + Vector3(0, a.y, 0), p0 + r0 * b.x + Vector3(0, b.y, 0),
				p1 + r1 * b.x + Vector3(0, b.y, 0), p1 + r1 * a.x + Vector3(0, a.y, 0), normal,
				PackedVector2Array([Vector2(u[k], d0) / meters, Vector2(u[k + 1], d0) / meters, Vector2(u[k + 1], d1) / meters, Vector2(u[k], d1) / meters]))


func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _build_road() -> void:
	var road := _tool()
	var border := _tool()
	var curbs: Array[SurfaceTool] = [_tool(), _tool()]
	var dash := _tool()
	var w: float = road_half_width
	var flat: Array[Vector2] = [Vector2(-w, 0.03), Vector2(0, 0.03), Vector2(w, 0.03)]
	for s in _solid_spans():
		_strip(flat, s.x, s.y, 3.0, float((data["piso"] as Dictionary)["m"]), road)
		for side: float in [-1.0, 1.0]:
			var edge: Array[Vector2] = [Vector2(side * w, -0.01), Vector2(side * wall_offset, -0.01)]
			_strip(edge, s.x, s.y, 3.0, float((data["chao"] as Array)[2]) if data.has("chao") else 4.0, border)
			var curb: Array[Vector2] = [Vector2(side * w, 0.05), Vector2(side * (w + 0.9), 0.05)]
			var i: int = 0
			var d: float = s.x
			while d < s.y - 0.1:
				_strip(curb, d, minf(d + 3.0, s.y), 3.0, 4.0, curbs[i % 2])
				d += 3.0
				i += 1
		var c: float = s.x + 2.0
		var mid: Array[Vector2] = [Vector2(-0.2, 0.06), Vector2(0.2, 0.06)]
		while c < s.y - 5.0:
			_strip(mid, c, c + 4.0, 2.0, 4.0, dash)
			c += 11.0
	_flat_piece(road, _floor_mat)
	var ground: StandardMaterial3D = _side_mat
	if data.has("chao"):
		ground = SecretLib.photo("res://assets/textures/" + str(data["chao"][0]), SecretLib.hex(int(data["chao"][1])))
	_flat_piece(border, ground)
	for i in 2:
		var glow: float = curb_glow
		_flat_piece(curbs[i], SecretLib.neon(curb_colors[i], glow) if glow > 0.9 else _flat_mat(curb_colors[i], 0.6, glow))
	_flat_piece(dash, SecretLib.neon(line_color, 1.0) if curb_glow > 0.9 else _flat_mat(line_color, 0.8))


func _flat_piece(st: SurfaceTool, m: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A colisão é a da pista comum; aqui muda só a aparência: mureta grossa, com abertura para o trem.
func _build_walls() -> void:
	super._build_walls()
	if NetworkManager.is_headless():
		return
	for c in get_node("Walls").get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var jeito: Dictionary = data["muroJeito"]
	var colors: Array = jeito["cores"]
	var h: float = float(jeito["alt"])
	var sts: Array[SurfaceTool] = []
	for c in colors:
		sts.append(_tool())
	var step: float = path.length / float(roundi(path.length / 14.0 / float(colors.size())) * colors.size())
	var d: float = 0.0
	var i: int = 0
	while d < path.length - 0.5:
		var gap: bool = false
		for z: Dictionary in path.hazards:
			gap = gap or (str(z["vis"]) == "trem" and absf(path.signed_delta(d + step * 0.5, float(z["d"]) + 2.7)) < step * 0.5 + 3.0)
		if not gap:
			for side: float in [-1.0, 1.0]:
				var a: float = side * wall_offset
				var b: float = side * (wall_offset + 0.6)
				var wall: Array[Vector2] = [Vector2(a, -0.1), Vector2(a, h), Vector2(b, h), Vector2(b, -0.1)]
				_strip(wall, d, d + step, 3.5, 1.0, sts[i % sts.size()])
		d += step
		i += 1
	for k in sts.size():
		var mi := MeshInstance3D.new()
		mi.mesh = sts[k].commit()
		mi.material_override = _wall_mat(int(colors[k]))
		add_child(mi)


# ---------- rampas no tema da pista

func _dress_ramp(body: Node3D, _kind: String, w: float, l: float, h: float) -> void:
	var deck: StandardMaterial3D
	match id:
		"dinos", "submersa":
			super._dress_ramp(body, "madeira", w, l, h)
			return
		"castelo", "vulcao":
			super._dress_ramp(body, "pedra", w, l, h)
			return
		"doces": # biscoito
			deck = ProcMesh.tex_mat("n_reboco.jpg", Color(0.93, 0.68, 0.38), 3.0, 0.7)
		"brinquedos":
			deck = ProcMesh.mat(Color(1.0, 0.78, 0.16), 0.35)
		_:
			deck = ProcMesh.tex_mat("n_metal.jpg", gate_color.lightened(0.15), 3.0, 0.4, 0.3)
	var n: Vector3 = Vector3(0, l, h).normalized()
	var top := _tool()
	var wall := _tool()
	var paint := _tool()
	var y: float = 0.07
	_quad(top, Vector3(-w, y, 0), Vector3(w, y, 0), Vector3(w, h + y, -l), Vector3(-w, h + y, -l), n)
	_quad(wall, Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(w, h + y, -l), Vector3(-w, h + y, -l), Vector3(0, 0, -1))
	for sx: float in [-1.0, 1.0]:
		_tri(wall, Vector3(w * sx, 0, 0), Vector3(w * sx, 0, -l), Vector3(w * sx, h + y, -l), Vector3(sx, 0, 0))
	for i in 3:
		var t: float = 0.12 + 0.26 * float(i)
		for sx: float in [-1.0, 1.0]:
			var pts: Array[Vector3] = []
			for q: Vector2 in [Vector2(sx * 4.2, t), Vector2(0, t + 0.16), Vector2(0, t + 0.26), Vector2(sx * 4.2, t + 0.1)]:
				pts.append(Vector3(q.x, h * q.y + y + 0.03, -l * q.y))
			_quad(paint, pts[0], pts[1], pts[2], pts[3], n)
	_surface(body, top, _two_sided(deck))
	_surface(body, wall, _two_sided(deck))
	_surface(body, paint, SecretLib.neon(curb_colors[0], maxf(curb_glow, 1.0)))
	if id == "doces": # gotas de chocolate
		var chips := Node3D.new()
		body.add_child(chips)
		for i in 26:
			var u := Vector2(fposmod(float(i) * 0.618, 1.0) * 2.0 - 1.0, fposmod(float(i) * 0.377, 1.0))
			ProcMesh.sphere(chips, 0.42, Vector3(u.x * (w - 0.8), h * u.y + y, -l * u.y), Color(0.24, 0.12, 0.07), Vector3(1, 0.4, 1), 0.4)
		ProcMesh.merge_meshes(chips)
