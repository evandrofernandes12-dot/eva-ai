class_name SecretLife
extends Node3D
## Tudo o que se mexe na pista secreta: os perigos (no ritmo do relógio da corrida, igual em todos os
## aparelhos), os bichos e brinquedos do cenário e as portas-fantasma do castelo.

const FAR: float = 230.0 # mais longe que isto o perigo não é animado

var track: TrackSecret
var path: TrackPath
var _hazards: Array[Dictionary] = []
var _living: Array[Dictionary] = []
var _doors: Array[Dictionary] = []
var _t: float = 0.0


func _ready() -> void:
	path = track.path
	var file: String = track.id + "_moldes"
	for h: Dictionary in path.hazards:
		var node: Node3D = SecretLib.model(file, str(h["vis"]))
		if node == null:
			continue
		var d: float = float(h["d"]) + float(h["len"]) * 0.5
		var lat: float = float(h["lat"])
		var side: float = float(h["lado"])
		var vis: String = str(h["vis"])
		var turn: float = 0.0
		if vis in ["rex", "gato", "tentaculo"]:
			lat = side * (38.0 if vis == "gato" else 15.0)
			turn = side * PI * 0.5
		elif vis == "trem":
			turn = -PI * 0.5
		var frame := Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP) * Basis(Vector3.UP, turn), path.point_at(d) + path.right_at(d) * lat)
		node.transform = frame
		add_child(node)
		var item: Dictionary = {"h": h, "n": node, "v": vis, "base": frame, "mid": path.point_at(d), "right": path.right_at(d), "p": {}}
		match vis:
			"rex":
				item["p"] = {"corpo": SecretLib.part(node, "corpo"), "cabeca": SecretLib.part(node, "cabeca"), "boca": SecretLib.part(node, "boca")}
			"gato":
				item["p"] = {"pata": SecretLib.part(node, "pata"), "cabeca": SecretLib.part(node, "cabeca"), "rabo": SecretLib.part(node, "rabo")}
			"tentaculo":
				for i in 6:
					item["p"]["seg%d" % i] = SecretLib.part(node, "seg%d" % i)
			"laje", "bloco":
				node.scale = Vector3(float(h["half"]) * 2.0 - 0.1, 1.2, float(h["len"]) - 0.1)
			"meteoro":
				item["alvo"] = _target_ring(frame.origin, float(h["half"]))
			"jato":
				item["alvo"] = _target_ring(frame.origin, float(h["half"]))
			"trem":
				_rails(frame)
		_hazards.append(item)
	for v: Dictionary in track.data["vivos"]:
		var node: Node3D = SecretLib.model(file, str(v["m"]))
		if node == null:
			continue
		node.position = Vector3(float(v["x"]), float(v["y"]), float(v["z"]))
		node.rotation.y = float(v["ry"])
		node.scale = Vector3.ONE * float(v["s"])
		add_child(node)
		var parts: Dictionary = {}
		for key: String in ["asa0", "asa1", "rabo", "cabeca", "perna0", "perna1", "perna2", "perna3", "braco0", "braco1", "gira"]:
			var p: Node3D = SecretLib.part(node, key)
			if p != null:
				parts[key] = p
		_living.append({"v": v, "n": node, "p": parts, "a": str(v["a"])})
	if track.data.has("portas"):
		for q: Dictionary in track.data["portas"]:
			_doors.append(_ghost_door(q))


func _process(delta: float) -> void:
	_t += delta
	var cam: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	for item in _hazards:
		var near: bool = eye.distance_to(item["mid"] as Vector3) < FAR
		(item["n"] as Node3D).visible = near
		if near:
			_step_hazard(item)
	for item in _living:
		_step_living(item)
	for door in _doors:
		_step_door(door, delta)


# ===================================================================== perigos

func _step_hazard(item: Dictionary) -> void:
	var h: Dictionary = item["h"]
	var n: Node3D = item["n"]
	var base: Transform3D = item["base"]
	var f: float = path.hazard_phase(h, path.clock)
	var p: Dictionary = item["p"]
	var across: Vector3 = (item["mid"] as Vector3) + (item["right"] as Vector3) * path.hazard_lat(h, path.clock)
	match str(item["v"]):
		"meteoro":
			var fall: float = clampf((f - 0.2) / 0.3, 0.0, 1.0)
			var gone: float = clampf((f - 0.6) / 0.12, 0.0, 1.0)
			n.position = base.origin + Vector3(0, lerpf(70.0, 1.2, fall * fall) - gone * 4.0, 0) + (item["right"] as Vector3) * (1.0 - fall) * 26.0
			n.rotation = Vector3(f * 14.0, f * 9.0, 0) if fall < 1.0 else n.rotation
			n.visible = f > 0.2 and gone < 1.0
			_step_ring(item, clampf(f / 0.5, 0.0, 1.0) if f < 0.6 else 0.0)
		"jato":
			var on: float = smoothstep(0.46, 0.52, f) * (1.0 - smoothstep(0.76, 0.82, f))
			n.scale = Vector3(1, maxf(on * (1.0 + sin(_t * 40.0) * 0.06), 0.01), 1)
			n.visible = on > 0.02
			_step_ring(item, clampf((f - 0.15) / 0.35, 0.0, 1.0) if f < 0.8 else 0.0)
		"machado":
			var swing: float = cos((path.clock / float(h["per"]) + float(h["fase"])) * PI) * 1.05
			n.transform = Transform3D(base.basis * Basis(Vector3.BACK, swing), base.origin + Vector3(0, 16.6, 0))
		"fantasma":
			n.position = across + Vector3(0, 0.7 + sin(_t * 3.0 + float(h["d"])) * 0.35, 0)
			n.scale = Vector3.ONE * 1.5
			n.rotation.y = base.basis.get_euler().y + PI + cos(f * TAU) * 0.6
		"bala":
			var out: float = maxf(absf(path.hazard_lat(h, path.clock)) - 11.5, 0.0)
			n.position = across + Vector3(0, 2.3 + minf(out * 1.2, 2.2), 0)
			n.transform.basis = base.basis * Basis(Vector3.BACK, -path.hazard_lat(h, path.clock) / 2.3)
		"comilao":
			n.position = across + Vector3(0, 3.3 + absf(sin(_t * 5.0)) * 0.3, 0)
			n.rotation.y = base.basis.get_euler().y - PI * 0.5 * signf(cos(f * TAU))
			n.scale = Vector3(1, 1.0 + 0.08 * sin(_t * 14.0), 1)
		"trem":
			n.position = across + (item["right"] as Vector3) * 7.0 + Vector3(0, 0.15 + absf(sin(_t * 9.0)) * 0.12, 0)
		"rex":
			var bite: float = _strike(f, 0.36, 0.5, 0.64, 0.82)
			n.position = base.origin - base.basis.z * bite * 5.0
			_rot_x(p, "corpo", -bite * 0.32 + sin(_t * 1.6) * 0.02)
			_rot_x(p, "cabeca", -bite * 0.45 + sin(_t * 1.6 + 1.0) * 0.05)
			_rot_x(p, "boca", 0.25 + bite * 0.35 if bite < 0.95 else 0.05)
		"gato":
			var slap: float = _strike(f, 0.3, 0.5, 0.64, 0.8)
			_rot_x(p, "pata", -0.15 + _strike(f, 0.12, 0.34, 0.36, 0.5) * 0.5 - slap * 1.25)
			_rot_x(p, "cabeca", -0.12 + sin(_t * 1.2) * 0.06)
			if p["rabo"] != null:
				(p["rabo"] as Node3D).rotation.y = sin(_t * 1.8) * 0.5
		"tentaculo":
			var hit: float = _strike(f, 0.3, 0.5, 0.66, 0.9)
			var pull: float = _strike(f, 0.05, 0.3, 0.32, 0.48)
			for i in 6:
				var a: float = 0.13 + sin(_t * 1.5 + float(i) * 0.7 + float(h["d"])) * 0.09 * (1.0 - hit) - pull * 0.16
				_rot_x(p, "seg%d" % i, -lerpf(a, [0.75, 0.42, 0.22, 0.1, 0.04, 0.02][i], hit))
		"gelatina":
			var wob: float = sin(_t * 5.0 + float(h["d"])) * 0.07
			n.scale = Vector3(1.0 - wob * 0.5, 1.0 + wob, 1.0 - wob * 0.5)
		"laje", "bloco":
			var warn: float = float(h["de"])
			var drop: float = 0.0
			if f > warn:
				drop = clampf((f - warn) / 0.12, 0.0, 1.0)
				if f > float(h["ate"]) - 0.06:
					drop = clampf((float(h["ate"]) - f) / 0.06, 0.0, 1.0)
			elif f > warn - 0.17: # treme antes de cair
				n.position = base.origin + Vector3(sin(_t * 55.0) * 0.09, sin(_t * 47.0) * 0.05, 0)
				return
			if str(item["v"]) == "laje":
				n.position = base.origin - Vector3(0, drop * drop * 9.0, 0)
				n.visible = drop < 0.98
			else:
				var k: float = maxf(1.0 - drop, 0.001)
				n.scale = Vector3((float(h["half"]) * 2.0 - 0.1) * k, 1.2 * k, (float(h["len"]) - 0.1) * k)
				n.position = base.origin
				n.visible = k > 0.02


## 0 parado, sobe até 1 entre a e b, segura até c e volta a 0 em d.
func _strike(f: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, f) * (1.0 - smoothstep(c, d, f))


func _rot_x(parts: Dictionary, key: String, angle: float) -> void:
	if parts.get(key) != null:
		(parts[key] as Node3D).rotation.x = angle


## Marca no chão onde o perigo vai cair.
func _target_ring(at: Vector3, radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.8
	mesh.outer_radius = radius
	mesh.rings = 32
	mesh.ring_segments = 6
	ring.mesh = mesh
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = at + Vector3(0, 0.12, 0)
	ring.material_override = SecretLib.neon(Color(1.0, 0.25, 0.1), 1.6)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring


func _step_ring(item: Dictionary, amount: float) -> void:
	var ring: MeshInstance3D = item["alvo"]
	ring.visible = amount > 0.02 and (amount >= 1.0 or int(_t * (4.0 + amount * 10.0)) % 2 == 0)


func _rails(frame: Transform3D) -> void:
	var holder := Node3D.new()
	holder.transform = frame
	add_child(holder)
	for sx: float in [-2.4, 2.4]:
		ProcMesh.box(holder, Vector3(0.35, 0.16, 70.0), Vector3(sx, 0.06, 0), Color(0.75, 0.78, 0.85), Vector3.ZERO, 0.3, 0.6)
	for i in 29:
		ProcMesh.box(holder, Vector3(6.4, 0.1, 0.8), Vector3(0, 0.04, -35.0 + 2.5 * float(i)), Color(0.55, 0.34, 0.16))
	ProcMesh.merge_meshes(holder)


# ===================================================================== cenário vivo

func _step_living(item: Dictionary) -> void:
	var v: Dictionary = item["v"]
	var n: Node3D = item["n"]
	var p: Dictionary = item["p"]
	var at := Vector3(float(v["x"]), float(v["y"]), float(v["z"]))
	var rate: float = float(v["v"])
	var shift: float = float(v["f"])
	var size: float = float(v["s"])
	var ang: float = shift + rate * _t
	match str(item["a"]):
		"orbita", "anda":
			n.position = at + Vector3(cos(ang) * float(v["r"]), sin(_t * 0.8 + shift) * (0.0 if str(item["a"]) == "anda" else 1.4), sin(ang) * float(v["r"]))
			n.rotation.y = -ang + (PI if rate > 0.0 else 0.0)
		"flutua":
			n.position = at + Vector3(0, sin(_t * maxf(absf(rate), 0.8) + shift) * 0.8, 0)
		"sobe":
			n.position = at + Vector3(0, fposmod(_t * maxf(absf(rate), 1.0) + shift * 5.0, 24.0), 0)
		"pula":
			var j: float = absf(sin(_t * maxf(absf(rate), 2.0) + shift))
			n.position = at + Vector3(0, j * 1.4 * size, 0)
			n.scale = Vector3(size, size * (0.92 + j * 0.12), size)
		"gira":
			n.rotation.y = float(v["ry"]) + ang * maxf(1.0, 2.0 / maxf(absf(rate), 0.5))
		"cai":
			n.position = at + Vector3(0, fposmod(shift * 7.0 - _t * maxf(absf(rate), 3.0), 80.0) - at.y - 6.0, 0)
		"respira":
			n.scale = Vector3(size, size * (1.0 + sin(_t * 1.3 + shift) * 0.03), size)
		"passo":
			n.position = at + Vector3(0, absf(sin(_t * 2.0 + shift)) * 0.3, 0)
	if p.is_empty():
		return
	if p.has("asa0"): # batida de asas
		var flap: float = sin(_t * (9.0 if str(v["m"]) == "morcego" else 3.2) + shift) * 0.55
		(p["asa0"] as Node3D).rotation.z = -flap
		if p.has("asa1"):
			(p["asa1"] as Node3D).rotation.z = flap
	if p.has("rabo"):
		(p["rabo"] as Node3D).rotation.y = sin(_t * 4.0 + shift) * 0.4
	if p.has("cabeca"):
		(p["cabeca"] as Node3D).rotation.x = sin(_t * 0.9 + shift) * 0.08
	var walk: bool = str(item["a"]) in ["anda", "passo"]
	for i in 4:
		if p.has("perna%d" % i):
			(p["perna%d" % i] as Node3D).rotation.x = sin(_t * 2.6 + (PI if i in [1, 2] else 0.0)) * (0.38 if walk else 0.0)
	for i in 2:
		if p.has("braco%d" % i):
			(p["braco%d" % i] as Node3D).rotation.x = sin(_t * 5.0 + shift + float(i) * PI) * 0.7
	if p.has("gira"):
		(p["gira"] as Node3D).rotation.z = _t * 26.0


# ===================================================================== portas-fantasma (espelho que quebra e se refaz)

func _ghost_door(q: Dictionary) -> Dictionary:
	var d: float = float(q["d"])
	var w: float = float(q["larg"])
	var h: float = float(q["alt"])
	var mi := MeshInstance3D.new()
	mi.mesh = _shards(w, h)
	mi.transform = Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP), path.point_at(d))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 20.0
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/porta_fantasma.gdshader") as Shader
	m.set_shader_parameter("tamanho", Vector2(w, h))
	mi.material_override = m
	add_child(mi)
	return {"d": d, "m": m, "t": 99.0, "last": {}}


## Painel cortado em cacos irregulares. UV = posição na porta; UV2 e COLOR guardam o centro e a sorte do caco.
func _shards(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 12
	var rows: int = 7
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var grid: Array[Vector2] = []
	for y in rows + 1:
		for x in cols + 1:
			var p := Vector2(float(x) / float(cols), float(y) / float(rows))
			if x > 0 and x < cols:
				p.x += rng.randf_range(-0.032, 0.032)
			if y > 0 and y < rows:
				p.y += rng.randf_range(-0.05, 0.05)
			grid.append(p)
	for y in rows:
		for x in cols:
			var i: int = y * (cols + 1) + x
			var quad: Array[int] = [i, i + 1, i + cols + 2, i + cols + 1]
			var cut: Array = [[0, 1, 2], [0, 2, 3]] if rng.randf() < 0.5 else [[0, 1, 3], [1, 2, 3]]
			for tri: Array in cut:
				var a: Vector2 = grid[quad[int(tri[0])]]
				var b: Vector2 = grid[quad[int(tri[1])]]
				var c: Vector2 = grid[quad[int(tri[2])]]
				var mid: Vector2 = (a + b + c) / 3.0
				var luck := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
				for p: Vector2 in [a, b, c]:
					st.set_color(luck)
					st.set_normal(Vector3.BACK)
					st.set_uv(p)
					st.set_uv2(mid)
					st.add_vertex(Vector3((p.x - 0.5) * w, p.y * h, 0))
	return st.commit()


func _step_door(door: Dictionary, delta: float) -> void:
	door["t"] = float(door["t"]) + delta
	var last: Dictionary = door["last"]
	for node in get_tree().get_nodes_in_group("karts"):
		var k: KartController = node as KartController
		if k == null:
			continue
		var gap: float = path.signed_delta(float(door["d"]), k.path_dist + 1.6)
		if last.has(k) and float(last[k]) < 0.0 and gap >= 0.0 and gap < 8.0 and float(door["t"]) > 0.6:
			door["t"] = 0.0
			(door["m"] as ShaderMaterial).set_shader_parameter("batida", Vector2(k.lateral, 1.0))
			var cam: Camera3D = get_viewport().get_camera_3d()
			if cam != null and cam.global_position.distance_to(k.global_position) < 60.0:
				AudioManager.play_sfx("vidro")
		last[k] = gap
	(door["m"] as ShaderMaterial).set_shader_parameter("quebrada", float(door["t"]))
