class_name MenuWorld
extends Node3D
## Cenário vivo do menu: quatro karts correndo por uma estrada sem fim que muda de época ao cruzar a Fenda.
## Os karts ficam parados no lugar e é a estrada que anda (de -Z para +Z); a câmera vai na frente, olhando para trás.

signal ready_to_show

const STRIP: float = 80.0      # comprimento do pedaço de estrada que se repete
const COPIES: int = 4
const SPEED: float = 21.0
const ERA_TIME: float = 14.0   # segundos em cada época
const CAM: Vector3 = Vector3(4.6, 2.5, -8.2)

const ERAS: Array[Dictionary] = [
	{"chao": "grama.jpg", "tom": Color(0.62, 0.82, 0.5), "pista": Color(0.8, 0.74, 0.7), "faixa": Color(0.95, 0.9, 0.75),
		"guia": [Color(0.86, 0.36, 0.12), Color(0.94, 0.9, 0.8)], "brilho": 0.0, "nevoa": Color(0.74, 0.84, 0.95),
		"sol": Color(1.0, 0.82, 0.6), "luz": 1.35, "ambiente": Color(0.68, 0.72, 0.85)},
	{"chao": "neve.jpg", "tom": Color(0.62, 0.72, 0.98), "pista": Color(0.42, 0.46, 0.68), "faixa": Color(1.0, 0.45, 0.9),
		"guia": [Color(0.3, 0.9, 1.0), Color(0.9, 0.35, 0.95)], "brilho": 1.2, "nevoa": Color(0.3, 0.26, 0.62),
		"alto": Color(0.05, 0.05, 0.22), "sol": Color(0.75, 0.82, 1.0), "luz": 0.95, "ambiente": Color(0.5, 0.52, 0.85)},
	{"chao": "pedra.jpg", "tom": Color(0.6, 0.5, 0.78), "pista": Color(0.5, 0.5, 0.62), "faixa": Color(0.55, 0.95, 1.0),
		"guia": [Color(1.0, 0.72, 0.2), Color(0.35, 0.3, 0.5)], "brilho": 0.9, "nevoa": Color(0.2, 0.1, 0.3),
		"alto": Color(0.02, 0.01, 0.07), "sol": Color(1.0, 0.92, 0.85), "luz": 1.15, "ambiente": Color(0.5, 0.42, 0.66)},
]

var _env: Environment
var _sun: DirectionalLight3D
var _skies: Array[Sky] = []
var _roots: Array[Node3D] = []         # uma época em cada nó
var _strips: Array[Node3D] = []        # pedaços que andam
var _slides: Array[StandardMaterial3D] = [] # chão e asfalto: a textura anda
var _slide_scale: Array[float] = []
var _karts: Array[KartVisuals] = []
var _prev_x: Array[float] = []
var _portal: PortalFX
var _flash: ColorRect
var _era: int = 0
var _era_t: float = 0.0
var _scroll: float = 0.0
var _t: float = 0.0
var _running: bool = false


func _ready() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_density = 0.004
	_env.fog_sky_affect = 0.0
	TrackBase.polish(_env)
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-38.0, 150.0, 0.0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 45.0
	add_child(_sun)
	var cam := Camera3D.new()
	cam.fov = 52.0
	cam.far = 700.0
	add_child(cam)
	cam.look_at_from_position(CAM, Vector3(3.3, 2.75, 2.0), Vector3.UP)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = -1 # por cima do 3D e por baixo dos botões
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(0.72, 0.85, 1.0)
	_flash.modulate.a = 0.0
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_assemble()


## Monta um pouco por quadro, para o menu aparecer na hora.
func _assemble() -> void:
	await get_tree().process_frame
	_build_era(0)
	await get_tree().process_frame
	var crew: Array[RacerStats] = [Global.selected_racer if Global.selected_racer != null else Global.racers[0]]
	var others: Array[RacerStats] = Global.racers.filter(func(r: RacerStats) -> bool: return r != crew[0])
	others.shuffle()
	crew.append_array(others.slice(0, 3))
	for stats in crew:
		var k := KartVisuals.new()
		add_child(k)
		k.build(stats)
		_karts.append(k)
		_prev_x.append(0.0)
		await get_tree().process_frame
	_use_era(0)
	_running = true
	ready_to_show.emit()
	if UIStyle.calm():
		return # quem pediu menos movimento vê a cena parada, sem troca de época
	for i in range(1, ERAS.size()):
		await get_tree().create_timer(1.2).timeout
		_build_era(i)
	if Global.rehearsal.begins_with("epoca"): # ensaio: --ensaio=menu:1
		_use_era(int(Global.rehearsal.trim_prefix("epoca")))
	_portal = PortalFX.new()
	_portal.rotation.y = PI # a boca olha para a câmera
	_portal.scale = Vector3.ONE * 1.25
	_portal.position = Vector3(0, 6.0, -400)
	_portal.visible = false
	add_child(_portal)


# ===================================================================== épocas

func _build_era(i: int) -> void:
	var e: Dictionary = ERAS[i]
	var root := Node3D.new()
	root.visible = false
	add_child(root)
	_roots.append(root)
	_floor(root, Vector2(520, 520), 7.0, str(e["chao"]), e["tom"] as Color, -0.02)
	_floor(root, Vector2(12.0, 300), 6.0, "asfalto.jpg", e["pista"] as Color, 0.0)
	var strip := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + i
	_road_marks(strip, e, rng)
	match i:
		0: _valley(strip, root, rng)
		1: _neon(strip, root, rng)
		_: _space(strip, root, rng)
	for c in COPIES:
		var piece: Node3D = strip if c == 0 else strip.duplicate() as Node3D
		piece.set_meta("copia", c)
		root.add_child(piece)
		_strips.append(piece)
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	if i == 0:
		var photo := PanoramaSkyMaterial.new()
		photo.panorama = ProcMesh.texture("ceu_dia.jpg")
		sky.sky_material = photo
	else:
		var grad := ProceduralSkyMaterial.new()
		grad.sky_top_color = e["alto"] as Color
		grad.sky_horizon_color = e["nevoa"] as Color
		grad.ground_horizon_color = e["nevoa"] as Color
		grad.ground_bottom_color = e["alto"] as Color
		grad.sun_angle_max = 0.0
		sky.sky_material = grad
	_skies.append(sky)


func _use_era(i: int) -> void:
	_era = i
	_era_t = 0.0
	var e: Dictionary = ERAS[i]
	for r in _roots.size():
		_roots[r].visible = r == i
	_env.sky = _skies[i]
	_env.fog_light_color = e["nevoa"] as Color
	_env.ambient_light_color = e["ambiente"] as Color
	_sun.light_color = e["sol"] as Color
	_sun.light_energy = float(e["luz"])


func _floor(root: Node3D, area: Vector2, meters: float, tex: String, tint: Color, y: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = area
	var m := StandardMaterial3D.new()
	m.albedo_texture = ProcMesh.texture(tex)
	m.albedo_color = tint
	m.roughness = 1.0
	m.metallic_specular = 0.15
	m.uv1_scale = Vector3(area.x / meters, area.y / meters, 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	_slides.append(m)
	_slide_scale.append(meters)


## Faixas do meio e guias coloridas.
func _road_marks(strip: Node3D, e: Dictionary, rng: RandomNumberGenerator) -> void:
	var dashes: Array[Transform3D] = []
	for i in int(STRIP / 5.0):
		dashes.append(Transform3D(Basis.IDENTITY, Vector3(0, 0.01, float(i) * 5.0)))
	_boxes(strip, Vector3(0.28, 0.03, 2.4), dashes, e["faixa"] as Color, float(e["brilho"]), rng)
	var tones: Array = e["guia"]
	for t in 2:
		var blocks: Array[Transform3D] = []
		for i in int(STRIP / 4.0):
			for side: float in [-6.2, 6.2]:
				blocks.append(Transform3D(Basis.IDENTITY, Vector3(side, 0.08, float(i) * 4.0 + float(t) * 2.0)))
		_boxes(strip, Vector3(0.6, 0.18, 2.0), blocks, tones[t] as Color, float(e["brilho"]), rng)


func _boxes(strip: Node3D, size: Vector3, at: Array[Transform3D], color: Color, glow: float, rng: RandomNumberGenerator) -> void:
	var b := BoxMesh.new()
	b.size = size
	Nature._multi(strip, b, ProcMesh.mat(color, 0.7, 0.0, glow), at, rng, 0.0, 0.0, false)


## Lugares sorteados fora da estrada.
func _spots(count: int, near: float, far: float, small: float, big: float, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in count:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * lerpf(near, far, pow(rng.randf(), 1.6)), 0, (float(i) + rng.randf()) / float(count) * STRIP)
		out.append(Nature._spin(p, rng.randf_range(small, big), rng))
	return out


func _rocks(strip: Node3D, count: int, tint: Color, rng: RandomNumberGenerator) -> void:
	for v in 3:
		Nature._multi(strip, Nature.rock_mesh(v), ProcMesh.tex_mat("pedra.jpg", tint, 2.0), _spots(count, 8.5, 45.0, 0.5, 2.2, rng), rng, 0.2, 0.0, true)


## Vale dos dinossauros.
func _valley(strip: Node3D, root: Node3D, rng: RandomNumberGenerator) -> void:
	Nature._multi(strip, Nature._tuft_mesh(), Nature._cut_mat("capim.png", Color(0.78, 0.95, 0.55)), _spots(260, 7.0, 34.0, 0.7, 1.5, rng), rng, 0.3, 0.0, false)
	_rocks(strip, 7, Color(0.86, 0.8, 0.72), rng)
	var palms := Node3D.new()
	strip.add_child(palms)
	for i in 8:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		FendaScenery.palm(palms, Vector3(side * rng.randf_range(9.5, 24.0), 0, float(i) * 10.0 + rng.randf() * 4.0), rng.randf_range(6.0, 9.5), rng.randf_range(-1.6, 1.6))
	ProcMesh.merge_meshes(palms)
	_hills(root, ProcMesh.tex_mat("grama.jpg", Color(0.5, 0.62, 0.42), 14.0, 1.0), rng)
	var volcano: MeshInstance3D = ProcMesh.cyl(root, 95.0, 105.0, Vector3(-120, 40, 330), Color(0.36, 0.27, 0.27), Vector3.ZERO, 20.0, 1.0)
	volcano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ProcMesh.cyl(root, 21.0, 3.0, Vector3(-120, 92.5, 330), Color(1.0, 0.42, 0.08), Vector3.ZERO, 20.0, 1.0, 0.0, 2.0)
	var beast := FendaScenery.facing(root, Vector3(-34, 0, 78), Vector3(0.5, 0, -1))
	FendaScenery.rex(beast, Color(0.4, 0.55, 0.26))
	ProcMesh.merge_meshes(beast)


## Fiorde de neon: pinheiros com neve e arcos de luz por cima da estrada.
func _neon(strip: Node3D, root: Node3D, rng: RandomNumberGenerator) -> void:
	var where: Array[Transform3D] = _spots(26, 10.0, 48.0, 0.9, 1.9, rng)
	for k in 3:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 2.0 - 0.45 * float(k)
		cone.height = 2.6
		cone.radial_segments = 8
		cone.rings = 1
		var layer: Array[Transform3D] = []
		for t in where:
			layer.append(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.0 + 1.35 * float(k), 0)))
		Nature._multi(strip, cone, ProcMesh.mat(Color(0.12, 0.36, 0.46).lerp(Color(0.85, 0.93, 1.0), 0.3 * float(k)), 0.9), layer, rng, 0.0, 0.0, true)
	_rocks(strip, 6, Color(0.75, 0.82, 1.0), rng)
	for i in 2:
		var tone: Color = Color(0.3, 0.9, 1.0) if i == 0 else Color(1.0, 0.35, 0.85)
		var hoop: MeshInstance3D = ProcMesh.torus(strip, 8.6, 9.0, Vector3(0, 0.0, 20.0 + 40.0 * float(i)), tone, Vector3(90, 0, 0))
		hoop.material_override = ProcMesh.mat(tone, 0.5, 0.0, 1.8)
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hills(root, ProcMesh.tex_mat("neve.jpg", Color(0.5, 0.58, 0.95), 14.0, 1.0), rng)
	FendaScenery.planet(root, Vector3(-150, 150, 420), 34.0, Color(0.95, 0.8, 0.95), [], Vector3.ZERO)


## Anéis de Saturno: cristais acesos, pedras flutuando e planetas.
func _space(strip: Node3D, root: Node3D, rng: RandomNumberGenerator) -> void:
	_rocks(strip, 9, Color(0.72, 0.6, 0.9), rng)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 3.4
	cone.radial_segments = 5
	cone.rings = 1
	for tone: Color in [Color(0.45, 0.95, 1.0), Color(0.95, 0.45, 1.0)]:
		var pins: Array[Transform3D] = []
		for t in _spots(16, 8.5, 34.0, 0.6, 1.8, rng):
			for k in 3:
				var tilt := Basis(Vector3(cos(TAU * float(k) / 3.0), 0, sin(TAU * float(k) / 3.0)), 0.4)
				pins.append(t * Transform3D(tilt, tilt * Vector3(0, 1.3, 0)))
		Nature._multi(strip, cone, ProcMesh.mat(tone, 0.3, 0.0, 0.9), pins, rng, 0.0, 0.0, false)
	var floating: Array[Transform3D] = _spots(14, 12.0, 60.0, 0.8, 3.0, rng)
	for i in floating.size():
		floating[i].origin.y = rng.randf_range(7.0, 26.0)
	Nature._multi(strip, Nature.rock_mesh(1), ProcMesh.tex_mat("pedra.jpg", Color(0.62, 0.52, 0.7), 2.0), floating, rng, 0.3, 0.0, false)
	FendaScenery.stars(root, rng, 130, 0.05)
	var rings: Array[Color] = [Color(0.9, 0.75, 0.5), Color(0.75, 0.55, 0.42)]
	FendaScenery.planet(root, Vector3(-120, 105, 380), 52.0, Color(0.92, 0.7, 0.42), rings, Vector3(24, 0, 18))
	FendaScenery.planet(root, Vector3(170, 150, 420), 20.0, Color(0.4, 0.75, 0.85), [], Vector3.ZERO)


func _hills(root: Node3D, m: StandardMaterial3D, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var a: float = lerpf(-1.1, 1.1, float(i) / 8.0)
		var r: float = rng.randf_range(55.0, 95.0)
		var ball: MeshInstance3D = ProcMesh.sphere(root, 1.0, Vector3(sin(a), 0, cos(a)) * 330.0, Color.WHITE, Vector3(r, rng.randf_range(22.0, 48.0), r))
		ball.material_override = m
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ===================================================================== movimento

func _process(delta: float) -> void:
	if not _running:
		return
	delta = minf(delta, 0.1)
	_t += delta
	if UIStyle.calm():
		_pose(delta, 0.0)
		return
	_scroll += SPEED * delta
	for s in _strips:
		if (s.get_parent() as Node3D).visible:
			s.position.z = fmod(_scroll, STRIP) + (float(int(s.get_meta("copia"))) - 1.0) * STRIP
	for i in _slides.size():
		_slides[i].uv1_offset.y = -fmod(_scroll / _slide_scale[i], 1.0)
	_pose(delta, SPEED)
	_cross(delta)


## Cada kart oscila no seu ritmo: ora um puxa a fila, ora outro.
func _pose(delta: float, speed: float) -> void:
	for i in _karts.size():
		var f: float = float(i)
		var x: float = [2.4, -2.9, 4.4, -0.4][i] + sin(_t * (0.5 + 0.09 * f) + f * 1.9) * 1.0
		var z: float = [0.4, 4.6, 7.6, 11.5][i] + sin(_t * (0.33 + 0.07 * f) + f * 2.3) * 1.6
		var side: float = (x - _prev_x[i]) / maxf(delta, 0.001) if _prev_x[i] != 0.0 else 0.0
		_prev_x[i] = x
		var drift: bool = speed > 0.0 and fmod(_t + f * 3.1, 11.0) > 9.4
		var k: KartVisuals = _karts[i]
		k.position = Vector3(x, 0.0, z)
		k.rotation.y = -atan2(side, SPEED)
		k.update_visuals(delta, speed, clampf(side * 0.9, -1.0, 1.0), drift, signf(side), 2, false, false, false, SPEED * 1.2)


## A Fenda vem de trás da câmera; no clarão a época muda e os karts saem de dentro dela.
func _cross(delta: float) -> void:
	_era_t += delta
	if _portal == null or _skies.size() < ERAS.size():
		return
	if _portal.visible:
		_portal.position.z += SPEED * delta
		_portal.step(1.0)
		if _portal.position.z > 190.0:
			_portal.visible = false
	if _era_t >= ERA_TIME:
		_use_era((_era + 1) % ERAS.size())
		_portal.position.z = CAM.z + 1.0
		_portal.visible = true
		_portal.step(1.0)
		_flash.modulate.a = 0.9
		var tw: Tween = create_tween()
		tw.tween_property(_flash, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
