class_name KartVisuals
extends Node3D
## Gera proceduralmente o kart + piloto a partir de RacerStats (primitivas via ProcMesh) e
## anima rodas, esterçamento, inclinação, drift, fumaça e faíscas.
## PONTO DE TROCA: para usar modelos .glb reais, substitua build() por um instanciador de
## PackedScene que exponha os mesmos nós de roda (ver _wheel()).
## Convenção: a frente do kart é -Z; comprimento ~2.6, largura ~1.8.

const DARK: Color = Color(0.13, 0.13, 0.15)
const RUST: Color = Color(0.48, 0.27, 0.17)
const METAL: Color = Color(0.55, 0.57, 0.6)
const SKIN: Color = Color(0.96, 0.76, 0.6)

static var dust_color: Color = Color(0.6, 0.46, 0.3, 0.8) # cada pista define a sua
var stats: RacerStats
var _body: Node3D
var _steer_pivots: Array[Node3D] = []
var _spin_nodes: Array[Node3D] = []
var _spin_radii: Array[float] = []
var _smokes: Array[CPUParticles3D] = []
var _exhaust_points: Array[Vector3] = [] # pontas de escapamento extras (vários canos)
var _sparks: CPUParticles3D
var _exhaust_pos: Vector3 = Vector3(0.5, 0.8, 1.3)
var _prop: Node3D
var _hover: bool = false
var _bob_t: float = 0.0
var _spin_angle: float = 0.0
var _lean: float = 0.0
var _steer_vis: float = 0.0

# ---- animação do piloto
var look_back: bool = false     # um rival está colado atrás
var look_side: float = 1.0      # 1 = olha por cima do ombro esquerdo, -1 = direito
var celebrating: bool = false   # cruzou a chegada / pódio
var _driver: Node3D
var _driver_base_y: float = 0.0
var _head: Node3D
var _cheer: Node3D              # braço levantado (comemoração)
var _arm_r: Array[Node3D] = []  # braço direito normal (some na comemoração)
var _stars: Node3D              # estrelinhas de tontura
var _trophy: Node3D
var _anim_t: float = 0.0
var _head_yaw: float = 0.0
var _hit_t: float = 0.0
var _jolt: float = 0.0
var _trick_on: bool = false
var trick: float = 0.0           # 0 a 1: giro da manobra no ar
var pitch: float = 0.0           # nariz para cima na rampa / no pulo
var _look_active: float = 0.0
var _look_cd: float = 0.0


func build(s: RacerStats) -> void:
	stats = s
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_steer_pivots.clear()
	_spin_nodes.clear()
	_spin_radii.clear()
	_prop = null
	_hover = false
	_driver = null
	_head = null
	_cheer = null
	_stars = null
	_trophy = null
	_arm_r.clear()
	_smokes.clear()
	_exhaust_points.clear()
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	if _try_custom_model(s.id):
		_build_fx()
		return
	var seat: Vector3 = _build_kart(s.kart_style, s.body_color, s.accent_color)
	var rig: Dictionary = _rig(s.kart_style, seat)
	_build_controls(rig, s.id)
	_build_driver(s.id, rig)
	_build_fx()
	_merge_static()


# ===================================================================== animação

func update_visuals(delta: float, speed: float, steer: float, drifting: bool, drift_dir: float,
		drift_level: int, boosting: bool, spinning: bool, offroad: bool, top_speed: float) -> void:
	if _body == null:
		return
	# rodas giram / esterçam
	for i in _spin_nodes.size():
		_spin_nodes[i].rotation.x -= speed * delta / _spin_radii[i]
	_steer_vis = lerpf(_steer_vis, steer, clampf(delta * 10.0, 0.0, 1.0))
	for p in _steer_pivots:
		p.rotation.y = -_steer_vis * 0.5
	if _prop != null:
		_prop.rotation.y += delta * (14.0 + absf(speed))

	# inclinação e ângulo de drift
	var ratio: float = clampf(absf(speed) / maxf(top_speed, 1.0), 0.0, 1.0)
	var lean_t: float = steer * ratio * 0.1
	var yaw_t: float = 0.0
	if drifting:
		yaw_t = -drift_dir * 0.38
		lean_t = drift_dir * 0.14
	_lean = lerpf(_lean, lean_t, clampf(delta * 8.0, 0.0, 1.0))
	_body.rotation.z = _lean
	_body.rotation.x = lerpf(_body.rotation.x, pitch, clampf(delta * 10.0, 0.0, 1.0))
	_body.rotation.y = lerpf(_body.rotation.y, yaw_t, clampf(delta * 9.0, 0.0, 1.0))

	# rodopio ao ser atingido
	if spinning:
		_spin_angle += delta * 14.0
		rotation.y = _spin_angle
	else:
		if absf(_spin_angle) > 0.0:
			_spin_angle = wrapf(_spin_angle, -PI, PI)
			_spin_angle = lerp_angle(_spin_angle, 0.0, clampf(delta * 12.0, 0.0, 1.0))
			if absf(_spin_angle) < 0.01:
				_spin_angle = 0.0
			rotation.y = _spin_angle
		if trick > 0.0: # manobra: uma volta completa
			_spin_angle = 0.0
			rotation.y = smoothstep(0.0, 1.0, trick) * TAU
			_trick_on = true
		elif _trick_on:
			_trick_on = false
			rotation.y = 0.0

	_animate_driver(delta, steer, drifting, drift_dir, spinning)

	if _hover:
		_bob_t += delta * 3.0
		_body.position.y = 0.3 + sin(_bob_t) * 0.08

	# partículas
	var smoke_col: Color = Color(0.55, 0.55, 0.57, 0.75)
	if boosting:
		smoke_col = Color(1.0, 0.6, 0.2, 0.95)
	elif offroad:
		smoke_col = dust_color
	for sm in _smokes:
		sm.emitting = true # solta fumaça até parado (motor ligado)
		sm.color = smoke_col
		sm.initial_velocity_min = 0.8 + ratio * 1.5
		sm.initial_velocity_max = 1.6 + ratio * 2.5
	if _sparks != null:
		_sparks.emitting = drifting
		_sparks.color = _drift_color(drift_level)


func _drift_color(level: int) -> Color:
	match level:
		1:
			return Color(0.35, 0.7, 1.0)
		2:
			return Color(1.0, 0.55, 0.15)
		3:
			return Color(0.8, 0.35, 1.0)
		_:
			return Color(1.0, 0.95, 0.6)


# ===================================================================== helpers

func _wheel(pos: Vector3, radius: float, width: float, tire: Color, hub: Color, steer: bool, spokes: bool = true) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	_body.add_child(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)
	# pneu redondo (anel) achatado para a largura da roda + cubo no meio
	var tire_mesh: MeshInstance3D = ProcMesh.torus(spinner, radius * 0.5, radius, Vector3.ZERO, tire, Vector3(0, 0, 90))
	tire_mesh.scale = Vector3(1.0, maxf(width / (radius * 0.5), 0.3), 1.0)
	ProcMesh.cyl(spinner, radius * 0.6, width * 0.9, Vector3.ZERO, hub, Vector3(0, 0, 90), -1.0, 0.4, 0.6)
	if spokes:
		ProcMesh.rbox(spinner, Vector3(width + 0.05, radius * 1.7, 0.07), Vector3.ZERO, hub.darkened(0.35))
	if steer:
		_steer_pivots.append(pivot)
	_spin_nodes.append(spinner)
	_spin_radii.append(radius)


# ===================================================================== estilos de kart
# Cada função devolve a posição do assento (onde o piloto é montado).

func _build_kart(style: String, c1: Color, c2: Color) -> Vector3:
	match style:
		"longship": return FendaCast.longship(self, c1, c2)
		"rocket": return FendaCast.rocket(self, c1, c2)
		"cauldron", "stonecar", "sarcophagus", "eggshell", "minijet", "meadbarrel": return FendaCrew.kart(style, self, c1, c2)
	return FendaGang.kart(style, self, c1, c2)


## Roda de carroça: aro de madeira, borracha fina e 8 raios.
func _spoked_wheel(pos: Vector3, radius: float, wood: Color) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	_body.add_child(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)
	ProcMesh.torus(spinner, radius * 0.8, radius, Vector3.ZERO, DARK, Vector3(0, 0, 90)).scale = Vector3(1, 1.8, 1)        # borracha larga
	ProcMesh.torus(spinner, radius * 0.66, radius * 0.84, Vector3.ZERO, wood, Vector3(0, 0, 90)).scale = Vector3(1, 1.45, 1) # aro encorpado
	ProcMesh.cyl(spinner, radius * 0.26, 0.24, Vector3.ZERO, wood.darkened(0.2), Vector3(0, 0, 90))
	ProcMesh.cyl(spinner, radius * 0.12, 0.3, Vector3.ZERO, DARK, Vector3(0, 0, 90))
	for i in 8:
		var arm := Node3D.new()
		arm.rotation.x = TAU * float(i) / 8.0
		spinner.add_child(arm)
		ProcMesh.rbox(arm, Vector3(0.09, radius * 0.56, 0.06), Vector3(0, radius * 0.46, 0), wood)
	_steer_pivots.append(pivot)
	_spin_nodes.append(spinner)
	_spin_radii.append(radius)


## Pneu off-road: grosso, com cravos em volta e cubo de metal enferrujado.
func _knobby_wheel(pos: Vector3, radius: float, width: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	_body.add_child(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)
	ProcMesh.torus(spinner, radius * 0.45, radius * 0.95, Vector3.ZERO, DARK, Vector3(0, 0, 90)).scale = Vector3(1, maxf(width / (radius * 0.5), 0.3), 1)
	ProcMesh.cyl(spinner, radius * 0.5, width * 0.85, Vector3.ZERO, Color(0.42, 0.26, 0.17), Vector3(0, 0, 90), -1.0, 0.7, 0.5)
	ProcMesh.cyl(spinner, radius * 0.15, width * 0.95, Vector3.ZERO, Color(0.3, 0.2, 0.14), Vector3(0, 0, 90), -1.0, 0.6, 0.5)
	for i in 14:
		var arm := Node3D.new()
		arm.rotation.x = TAU * float(i) / 14.0
		spinner.add_child(arm)
		ProcMesh.rbox(arm, Vector3(width * 0.9, 0.08, 0.12), Vector3(0, radius * 0.93, 0), DARK.lightened(0.05))
	_spin_nodes.append(spinner)
	_spin_radii.append(radius)


# ===================================================================== rig (volante/guidão e pés)

## Onde ficam as mãos e os pés de cada estilo de kart (coordenadas do kart; frente = -Z).
##  ctrl: "wheel" (volante redondo), "bar" (guidão), "lever" (alavanca)
##  grip: centro das mãos; gw: meia distância entre as mãos; anchor: base da coluna de direção
##  feet: centro dos pés (y = altura do piso/apoio); feet_x: afastamento lateral dos pés
func _rig(style: String, seat: Vector3) -> Dictionary:
	var r: Dictionary = {"seat": seat, "ctrl": "wheel", "gw": 0.17, "feet_x": 0.15,
		"grip": seat + Vector3(0, 0.46, -0.5), "anchor": seat + Vector3(0, 0.15, -0.85),
		"feet": seat + Vector3(0, -0.4, -0.5)}
	match style:
		"longship":
			r["anchor"] = Vector3(0, 0.75, -0.75)
			r["feet"] = Vector3(0, 0.58, -0.4)
		"rocket":
			r["anchor"] = Vector3(0, 1.15, -0.75)
			r["grip"] = seat + Vector3(0, 0.4, -0.66)
			r["feet"] = Vector3(0, 0.6, -0.4)
		_:
			FendaCrew.rig(style, r)
	return r


## Volante / guidão / alavanca na frente do piloto, preso ao kart por uma coluna.
func _build_controls(rig: Dictionary, id: String) -> void:
	var grip: Vector3 = rig["grip"]
	var anchor: Vector3 = rig["anchor"]
	var gw: float = rig["gw"]
	match str(rig["ctrl"]):
		"wheel":
			_limb(_body, anchor, grip + Vector3(0, -0.02, 0.06), 0.035, DARK)
			ProcMesh.torus(_body, 0.165, 0.215, grip, DARK, Vector3(60, 0, 0))
			ProcMesh.rbox(_body, Vector3(0.36, 0.035, 0.04), grip, METAL, Vector3(60, 0, 0), 0.4, 0.6)
			ProcMesh.sphere(_body, 0.05, grip, METAL)
		"bar":
			_limb(_body, anchor, grip, 0.04, METAL)
			ProcMesh.cyl(_body, 0.03, gw * 2.0 + 0.3, grip, METAL, Vector3(0, 0, 90), -1.0, 0.3, 0.8)
			for sx: float in [-1.0, 1.0]:
				ProcMesh.cyl(_body, 0.045, 0.14, grip + Vector3(sx * (gw + 0.06), 0, 0), Color(0.1, 0.1, 0.1), Vector3(0, 0, 90))
		"lever":
			_limb(_body, anchor, grip, 0.045, Color(0.4, 0.26, 0.15))
			ProcMesh.cyl(_body, 0.035, gw * 2.0 + 0.2, grip, Color(0.45, 0.3, 0.18), Vector3(0, 0, 90))
			# apoios dos pés
			var feet: Vector3 = rig["feet"]
			var fx: float = rig["feet_x"]
			for sx: float in [-1.0, 1.0]:
				ProcMesh.rbox(_body, Vector3(0.26, 0.04, 0.34), Vector3(sx * fx, feet.y - 0.02, feet.z), METAL, Vector3.ZERO, 0.4, 0.7)
				_limb(_body, Vector3(sx * fx * 0.55, 0.62, feet.z), Vector3(sx * fx, feet.y - 0.02, feet.z), 0.025, METAL)


## Cilindro de pontas arredondadas (cápsula) ligando os pontos a e b. Usado em braços, pernas e colunas.
static func _limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var dvec: Vector3 = b - a
	var length: float = dvec.length()
	if length < 0.001:
		return null
	var y: Vector3 = dvec / length
	var ref: Vector3 = Vector3.UP if absf(y.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x: Vector3 = y.cross(ref).normalized()
	var z: Vector3 = x.cross(y).normalized()
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = length + radius * 2.0
	m.radial_segments = 12
	m.rings = 3
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = ProcMesh.mat(color)
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


# ===================================================================== piloto

func _build_driver(id: String, rig: Dictionary) -> void:
	var seat: Vector3 = rig["seat"]
	var d := Node3D.new()
	d.name = "Driver"
	d.position = seat
	_body.add_child(d)
	_driver = d
	_driver_base_y = seat.y
	# pivô no pescoço: tudo da cabeça (chapéu, cabelo, olhos, bigode...) gira junto
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, 0.6, 0)
	d.add_child(_head)
	var hd := Node3D.new()
	hd.position = Vector3(0, -0.6, 0) # permite usar as mesmas coordenadas do piloto
	_head.add_child(hd)
	if id == "rexton":
		FendaCast.rexton(self, d, hd, rig)
		_build_stars()
		_stars.position.y = 0.95 # por cima do capacete
		return
	if id == "trixie":
		FendaCrew.trixie(self, d, hd, rig)
		_build_stars()
		_stars.position.y = 0.95
		return
	var look: Dictionary = FendaCrew.look(id)
	if not look.is_empty() or id == "brunhild":
		_head.scale = Vector3.ONE * 1.25 # cabeçona de desenho animado
	var shirt: Color = Color(0.9, 0.9, 0.9)
	var hair: Color = Color(0.25, 0.15, 0.1)
	if id == "brunhild":
		shirt = Color(0.16, 0.36, 0.5)
		hair = Color(0.96, 0.72, 0.28)
	shirt = look.get("shirt", shirt)
	hair = look.get("hair", hair)
	var skin: Color = look.get("skin", SKIN)
	var big: float = look.get("big", 1.0)
	# corpo
	ProcMesh.rbox(d, Vector3(0.55 * big, 0.55, 0.38 * big), Vector3(0, 0.3, 0), shirt)
	# cabeça
	ProcMesh.sphere(hd, 0.27 * big, Vector3(0, 0.82, 0), skin)
	ProcMesh.sphere(hd, 0.285 * big, Vector3(0, 0.87, 0.05), hair, Vector3(1, 0.95, 0.95))
	for sx: float in [-0.1, 0.1]:
		ProcMesh.sphere(hd, 0.055, Vector3(sx, 0.85, -0.25 * big), Color.WHITE)
		ProcMesh.sphere(hd, 0.03, Vector3(sx, 0.85, -0.295 * big), Color.BLACK)
	ProcMesh.sphere(hd, 0.05, Vector3(0, 0.78, -0.28 * big), look.get("nose", Color(0.95, 0.65, 0.5)) as Color) # nariz
	_build_limbs(d, id, rig, shirt, big)
	_build_stars()
	# acessórios por personagem
	if id == "brunhild":
		FendaCast.brunhild(d, hd)
	else:
		FendaCrew.dress(id, d, hd)


## Braços até as mãos no volante/guidão e pernas sentadas até o piso, com as roupas de cada personagem.
func _build_limbs(d: Node3D, id: String, rig: Dictionary, shirt: Color, big: float) -> void:
	var seat: Vector3 = rig["seat"]
	var grip: Vector3 = (rig["grip"] as Vector3) - seat     # em coordenadas do piloto
	var feet: Vector3 = (rig["feet"] as Vector3) - seat
	var gw: float = rig["gw"]
	var fx: float = rig["feet_x"]
	var pants: Color = Color(0.25, 0.2, 0.15)
	var shin: Color = pants
	var shoe: Color = Color(0.1, 0.08, 0.07)
	var skirt: Color = Color(0, 0, 0, 0)
	if id == "brunhild":
		pants = Color(0.3, 0.22, 0.18)
		shin = Color(0.88, 0.85, 0.78) # botas de pele
		shoe = Color(0.35, 0.2, 0.1)
	var look: Dictionary = FendaCrew.look(id)
	var skin: Color = look.get("skin", SKIN)
	pants = look.get("pants", pants)
	shin = look.get("shin", shin)
	shoe = look.get("shoe", shoe)
	skirt = look.get("skirt", skirt)
	var bare: bool = look.get("bare", false) # braços de fora
	# quadril
	ProcMesh.rbox(d, Vector3(0.5 * big, 0.2, 0.42 * big), Vector3(0, 0.02, 0.02), pants)
	if skirt.a > 0.0:
		ProcMesh.cyl(d, 0.36 * big, 0.26, Vector3(0, 0.02, -0.04), skirt, Vector3.ZERO, 0.27 * big)
	# pernas: coxa para a frente, canela até o pé no piso
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(side * 0.13 * big, 0.02, -0.05)
		var foot := Vector3(side * fx, feet.y + 0.07, feet.z)
		var knee := Vector3(side * lerpf(0.14 * big, fx, 0.5), maxf(foot.y + 0.3, 0.05), lerpf(-0.05, foot.z, 0.75))
		_limb(d, hip, knee, 0.085 * big, pants)
		_limb(d, knee, foot, 0.068 * big, shin)
		ProcMesh.rbox(d, Vector3(0.15, 0.11, 0.26), foot + Vector3(0, -0.02, -0.06), shoe)
	# braços: ombro -> cotovelo -> mão no volante/guidão
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.31 * big, 0.48, -0.02)
		var hand := Vector3(grip.x + side * gw, grip.y, grip.z + 0.03)
		var elbow: Vector3 = shoulder.lerp(hand, 0.5) + Vector3(side * 0.09, -0.1, 0.04)
		var robot: bool = id == "brunhild" and side > 0.0 # braço direito de metal
		var upper: Color = FendaCast.STEEL if robot else shirt
		if bare:
			upper = skin
		var parts: Array[Node3D] = [
			_limb(d, shoulder, elbow, 0.07 * big, upper),
			_limb(d, elbow, hand, 0.06 * big, upper),
			ProcMesh.sphere(d, 0.075, hand, Color(0.35, 0.38, 0.44) if robot else skin),
		]
		if robot:
			for joint: Vector3 in [shoulder, elbow]:
				parts.append(ProcMesh.sphere(d, 0.1, joint, FendaCast.NEON, Vector3.ONE, 0.2, 1.5))
		if side > 0.0:
			for p in parts:
				if p != null:
					_arm_r.append(p)
	# braço levantado para comemorar (escondido até cruzar a chegada)
	_cheer = Node3D.new()
	_cheer.position = Vector3(0.31 * big, 0.48, -0.02)
	_cheer.visible = false
	d.add_child(_cheer)
	if id == "brunhild":
		shirt = FendaCast.STEEL
	if bare:
		shirt = skin
	_limb(_cheer, Vector3.ZERO, Vector3(0.14, 0.28, 0.0), 0.07 * big, shirt)
	_limb(_cheer, Vector3(0.14, 0.28, 0.0), Vector3(0.1, 0.58, -0.02), 0.06 * big, shirt)
	ProcMesh.sphere(_cheer, 0.085, Vector3(0.1, 0.62, -0.02), skin)


# ===================================================================== animação do piloto

func _build_stars() -> void:
	_stars = Node3D.new()
	_stars.position = Vector3(0, 0.62, 0)
	_stars.visible = false
	_head.add_child(_stars)
	for i in 3:
		var a: float = TAU * float(i) / 3.0
		ProcMesh.sphere(_stars, 0.07, Vector3(cos(a) * 0.32, 0.0, sin(a) * 0.32), Color(1.0, 0.9, 0.2), Vector3.ONE, 0.3, 2.5)


## Tranco rápido da cabeça (batida entre karts).
func react_bump() -> void:
	_jolt = 1.0


## Usado no pódio: o piloto ergue um troféu dourado.
func give_trophy(special: Node3D = null) -> void:
	celebrating = true
	if _cheer == null or _trophy != null:
		return
	if special != null: # troféu da pista secreta
		_trophy = Node3D.new()
		_trophy.position = Vector3(0.1, 0.66, -0.02)
		_trophy.rotation.y = PI
		_cheer.add_child(_trophy)
		special.scale = Vector3.ONE * 0.36
		_trophy.add_child(special)
		return
	var gold: Color = Color(0.98, 0.8, 0.22)
	_trophy = Node3D.new()
	_trophy.position = Vector3(0.1, 0.68, -0.02)
	_cheer.add_child(_trophy)
	ProcMesh.cyl(_trophy, 0.08, 0.07, Vector3.ZERO, Color(0.25, 0.15, 0.08))
	ProcMesh.cyl(_trophy, 0.025, 0.14, Vector3(0, 0.1, 0), gold, Vector3.ZERO, -1.0, 0.25, 0.9)
	ProcMesh.cyl(_trophy, 0.08, 0.24, Vector3(0, 0.29, 0), gold, Vector3.ZERO, 0.16, 0.25, 0.9, 0.3)
	for sx: float in [-1.0, 1.0]:
		ProcMesh.torus(_trophy, 0.025, 0.08, Vector3(sx * 0.16, 0.3, 0), gold, Vector3(0, 0, 90), 0.9)


## Animação sem kart andando (pódio, prévia).
func animate_idle(delta: float) -> void:
	_animate_driver(delta, 0.0, false, 0.0, false)


func _animate_driver(delta: float, steer: float, drifting: bool, drift_dir: float, spinning: bool) -> void:
	_anim_t += delta
	if spinning:
		_hit_t = 0.9
	elif _hit_t > 0.0:
		_hit_t -= delta
	_jolt = maxf(_jolt - delta * 2.5, 0.0)
	# olhada para trás: dura ~1 s e só repete depois de um tempo
	_look_cd -= delta
	_look_active -= delta
	if look_back and _look_cd <= 0.0:
		_look_active = 1.0
		_look_cd = 3.5
	var yaw: float = -steer * 0.5          # olha para o lado da curva
	if drifting:
		yaw = -drift_dir * 0.75
	var pitch: float = 0.0
	var roll: float = 0.0
	if _look_active > 0.0:
		yaw = 1.9 * look_side
	if celebrating:
		yaw = sin(_anim_t * 3.0) * 0.35
		pitch = -0.15 + sin(_anim_t * 8.0) * 0.12
	if _hit_t > 0.0: # atingido: cabeça balançando, tonto
		var k: float = clampf(_hit_t, 0.0, 1.0)
		yaw = sin(_anim_t * 11.0) * 0.5 * k
		roll = sin(_anim_t * 17.0) * 0.35 * k
	roll += sin(_anim_t * 40.0) * _jolt * 0.25
	var t: float = clampf(delta * 8.0, 0.0, 1.0)
	if _head != null:
		_head_yaw = lerp_angle(_head_yaw, yaw, t)
		_head.rotation = Vector3(lerpf(_head.rotation.x, pitch, t), _head_yaw, lerpf(_head.rotation.z, roll, clampf(delta * 12.0, 0.0, 1.0)))
	if _cheer != null:
		_cheer.visible = celebrating
		for n in _arm_r:
			n.visible = not celebrating
		if celebrating:
			_cheer.rotation.z = sin(_anim_t * 6.0) * 0.35
	if _driver != null:
		_driver.position.y = _driver_base_y + (absf(sin(_anim_t * 6.0)) * 0.12 if celebrating else 0.0)
	if _stars != null:
		_stars.visible = _hit_t > 0.0
		if _stars.visible:
			_stars.rotation.y += delta * 6.0


## Junta as peças que se movem juntas (corpo, piloto, cabeça, cada roda, hélice) em poucas malhas.
func _merge_static() -> void:
	var groups: Array[Node3D] = [_body]
	for g: Node3D in [_driver, _head, _prop]:
		if g != null:
			groups.append(g)
	groups.append_array(_spin_nodes)
	for g in groups:
		g.set_meta("merge_group", true)
	var skip: Array = []
	skip.append_array(_arm_r)          # braço que some na comemoração
	for n: Node3D in [_cheer, _stars]: # aparecem/somem
		if n != null:
			skip.append(n)
	for g in groups:
		ProcMesh.merge_meshes(g, skip)


## Se existir res://assets/models/<id>.glb, usa o modelo 3D real no lugar do procedural.
## No modelo: um nó chamado "Head" gira com as animações; nós cujo nome começa com "Wheel" giram como rodas.
func _try_custom_model(id: String) -> bool:
	var path: String = "res://assets/models/%s.glb" % id
	if not ResourceLoader.exists(path):
		return false
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return false
	var inst: Node3D = scene.instantiate() as Node3D
	if inst == null:
		return false
	_body.add_child(inst)
	_head = inst.find_child("Head", true, false) as Node3D
	for n in inst.find_children("Wheel*", "Node3D", true, false):
		_spin_nodes.append(n as Node3D)
		_spin_radii.append(0.4)
	return true


# ===================================================================== efeitos

func _make_particles(color: Color, amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.emitting = false
	p.local_coords = false
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 16 if Global.rehearsal == "filme" else 6
	m.rings = 8 if Global.rehearsal == "filme" else 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = material
	p.mesh = m
	p.color = color
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	return p


func _build_fx() -> void:
	var points: Array[Vector3] = []
	points.append_array(_exhaust_points)
	if points.is_empty():
		points.append(_exhaust_pos)
	for pt in points:
		var sm: CPUParticles3D = _make_particles(Color(0.55, 0.55, 0.57, 0.75), 26, 1.1, 0.16)
		sm.position = pt
		sm.direction = Vector3(0, 0.7, 1.0)
		sm.spread = 18.0
		sm.initial_velocity_min = 0.8
		sm.initial_velocity_max = 1.6
		sm.gravity = Vector3(0, 1.4, 0)
		sm.damping_min = 1.0
		sm.damping_max = 2.0
		# nuvem: nasce pequena, cresce e vai sumindo
		var grow := Curve.new()
		grow.add_point(Vector2(0.0, 0.4))
		grow.add_point(Vector2(0.4, 1.3))
		grow.add_point(Vector2(1.0, 2.2))
		sm.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		sm.color_ramp = fade
		_body.add_child(sm)
		_smokes.append(sm)
	_sparks = _make_particles(Color(1.0, 0.95, 0.6), 30, 0.4, 0.07)
	_sparks.position = Vector3(0, 0.2, 1.0)
	_sparks.direction = Vector3(0, 1.0, 0.8)
	_sparks.spread = 50.0
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 5.0
	_sparks.gravity = Vector3(0, -9.0, 0)
	_body.add_child(_sparks)


## Corrida de Naves: o kart perde as rodas, ganha asas e turbinas e passa a flutuar.
func wear_ship(stats: RacerStats) -> void:
	var kit: Node3D = SecretLib.model("naves_moldes", "kit_nave")
	if kit == null or _body == null:
		return
	for n in _spin_nodes:
		n.visible = false
	kit.position = Vector3.ZERO
	_body.add_child(kit)
	_paint_kit(kit, stats.body_color)
	_hover = true


func _paint_kit(node: Node, color: Color) -> void:
	for c in node.get_children():
		_paint_kit(c, color)
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var tag: String = mi.mesh.surface_get_material(i).resource_name
		if tag == "kit_cor":
			mi.set_surface_override_material(i, ProcMesh.mat(color, 0.3, 0.2))
		elif tag == "kit_luz":
			mi.set_surface_override_material(i, SecretLib.neon(color.lerp(Color(0.4, 0.95, 1.0), 0.6), 2.0))


## Centro da cabeça do piloto (para a foto do rosto).
func head_position() -> Vector3:
	if _head == null:
		return Vector3(0, 1.6, 0)
	return _head.global_transform * Vector3(0, 0.25, 0)
