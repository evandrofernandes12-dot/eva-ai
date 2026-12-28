class_name PortalFX
extends Node3D
## Fenda no tempo: uma rachadura de luz que se alarga e vira um portal redondo de pedra.
## `step(k)` com k de 0 (fechado) a 1 (aberto). A boca olha para +Z e os karts entram em direção a -Z.

const R: float = 7.0
const STONES: int = 26

var _hole: MeshInstance3D
var _halo: MeshInstance3D
var _veil: MeshInstance3D
var _crack: MeshInstance3D
var _bolts: MeshInstance3D
var _light: OmniLight3D
var _stones: Array[Node3D] = []
var _t: float = 0.0
var _seed_at: int = -1


func _ready() -> void:
	var hole_mat := ShaderMaterial.new()
	hole_mat.shader = load("res://assets/shaders/portal.gdshader") as Shader
	hole_mat.set_shader_parameter("raio", R)
	hole_mat.set_shader_parameter("fundo", R * 2.6)
	hole_mat.render_priority = 1
	_hole = _mesh(_funnel(), hole_mat)
	_halo = _glow(R * 4.6, Color(0.35, 0.25, 1.0), 0.75, 1.0)
	_halo.position.z = -0.3
	_veil = _glow(R * 2.0, Color(0.4, 0.75, 1.0), 0.35, 0.0)
	_veil.position.z = 0.1
	var line := SecretLib.neon(Color(0.95, 0.88, 1.0), 2.6)
	_crack = _mesh(ImmediateMesh.new(), line)
	_bolts = _mesh(ImmediateMesh.new(), SecretLib.neon(Color(0.55, 0.92, 1.0), 2.2))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.45, 0.7, 1.0)
	_light.omni_range = 42.0
	_light.position.z = 5.0
	add_child(_light)
	for i in STONES:
		var stone: Node3D = SecretLib.model("portal", "peca%d" % i)
		if stone == null:
			break
		add_child(stone)
		_stones.append(stone)
	step(0.0)


func _mesh(m: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 10.0
	add_child(mi)
	return mi


func _glow(size: float, color: Color, power: float, ring: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/brilho.gdshader") as Shader
	m.set_shader_parameter("cor", color)
	m.set_shader_parameter("forca", power)
	m.set_shader_parameter("anel", ring)
	m.render_priority = 2
	return _mesh(q, m)


func _funnel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 14
	var sides: int = 48
	for i in rings + 1:
		var t: float = float(i) / float(rings)
		var r: float = lerpf(R, R * 0.12, t)
		for k in sides + 1:
			var a: float = TAU * float(k) / float(sides)
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -R * 2.6 * t))
	for i in rings:
		for k in sides:
			var a: int = i * (sides + 1) + k
			for v: int in [a, a + 1, a + sides + 2, a, a + sides + 2, a + sides + 1]:
				st.add_index(v)
	var last: int = (rings + 1) * (sides + 1)
	st.add_vertex(Vector3(0, 0, -R * 2.6))
	for k in sides:
		for v: int in [rings * (sides + 1) + k, rings * (sides + 1) + k + 1, last]:
			st.add_index(v)
	return st.commit()


func step(k: float) -> void:
	var crack: float = smoothstep(0.0, 0.22, k)
	var open: float = smoothstep(0.25, 0.7, k)
	var tail: float = clampf((k - 0.6) / 0.4, 0.0, 1.0)
	var el: float = 1.0 + sin(tail * PI * 3.0) * 0.06 * (1.0 - tail)
	var w: float = maxf(open * el, 0.001)
	_hole.scale = Vector3(w, lerpf(0.6, 1.0, open), maxf(open, 0.001))
	_hole.visible = open > 0.01
	_veil.scale = Vector3(w, lerpf(0.6, 1.0, open), 1.0)
	_veil.visible = open > 0.01
	_halo.scale = Vector3(lerpf(0.3, 1.0, open), 1.0, 1.0) * lerpf(0.5, 1.0, crack)
	_halo.visible = crack > 0.02
	_light.light_energy = crack * 2.0 + open * (5.0 + sin(_t * 17.0) * 0.6)
	var tick: int = int(_t * 14.0)
	if tick != _seed_at:
		_seed_at = tick
		_draw_crack(crack if open < 0.6 else 0.0)
		_draw_bolts(open > 0.3)
	for i in _stones.size():
		var late: float = float((i * 7) % STONES) / float(STONES) * 0.25
		var e: float = smoothstep(0.0, 1.0, clampf((k - 0.3 - late) / 0.3, 0.0, 1.0))
		var a: float = (float(i) + 0.5) / float(STONES) * TAU + (1.0 - e) * 2.2
		var r: float = lerpf(R * 3.2, R + 0.7, e)
		var s: Node3D = _stones[i]
		s.visible = e > 0.01
		s.position = Vector3(cos(a) * r, sin(a) * r, (1.0 - e) * (9.0 if i % 2 == 1 else -7.0))
		s.rotation = Vector3((1.0 - e) * 5.0, (1.0 - e) * 4.0, a - PI * 0.5)
		s.scale = Vector3.ONE * maxf(e, 0.01)


func _process(delta: float) -> void:
	_t += delta


## Fita em zigue-zague entre os pontos, sempre virada para a frente do portal.
func _ribbon(im: ImmediateMesh, pts: PackedVector3Array, width: float) -> void:
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var across: Vector3 = dir.cross(Vector3.BACK) * width * sin(PI * clampf(float(i) / float(pts.size() - 1), 0.04, 0.96))
		im.surface_add_vertex(pts[i] - across)
		im.surface_add_vertex(pts[i] + across)
	im.surface_end()


func _draw_crack(amount: float) -> void:
	var im: ImmediateMesh = _crack.mesh as ImmediateMesh
	im.clear_surfaces()
	if amount < 0.03:
		return
	for pass_i in 3:
		var pts := PackedVector3Array()
		for i in 13:
			var t: float = float(i) / 12.0
			pts.append(Vector3(lerpf(0.8, -0.8, t) + randf_range(-0.55, 0.55) * float(pass_i + 1) * 0.6, lerpf(1.1, -1.0, t) * R * amount, 0.25))
		_ribbon(im, pts, 0.3 if pass_i == 0 else 0.09)


func _draw_bolts(on: bool) -> void:
	var im: ImmediateMesh = _bolts.mesh as ImmediateMesh
	im.clear_surfaces()
	if not on:
		return
	for b in 5:
		var a: float = randf() * TAU
		var span: float = randf_range(0.35, 0.9)
		var pts := PackedVector3Array()
		for i in 9:
			var q: float = a + span * float(i) / 8.0
			var r: float = R + 0.7 + randf_range(-0.5, 1.1)
			pts.append(Vector3(cos(q) * r, sin(q) * r, 0.9 + randf_range(-0.3, 0.3)))
		_ribbon(im, pts, 0.1)
