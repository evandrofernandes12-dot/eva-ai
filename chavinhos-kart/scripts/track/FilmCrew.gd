class_name FilmCrew
extends Node3D
## Equipe de filmagem dos vídeos de divulgação (só pelo argumento --ensaio=filme:pista=0;poder=zuzu;...).
## Sem painel nem contagem: arruma os karts, solta o poder na hora marcada e filma com a câmera pedida.
## Opções: pista=N ou secreta=id · piloto=id · poder=id · quando=1.0 (segundos) · em=metros · lat=metros · vel=m/s
##   rivais=14/0,-9/2 (metros à frente / de lado) · foco=0 (0 = jogador, 1 = primeiro rival...) · limpa=1 (sem obstáculos) · caixas=1 (deixa as caixas de item)
##   cam=t/x/y/z,... e olha=t/x/y/z,... (em relação ao kart: direita, cima, frente) · fov=60 · parada=1 (câmera fixa)
##   antes=1.0 (segundos rodando antes de filmar) · portal=1 (abre a fenda) · chama=0/1/... (rivais que usam o poder)

static var orders: Dictionary = {}

var game: GameManager
var _cam: Camera3D
var _cast: Array[KartController] = []
var _lanes: Dictionary = {}
var _t: float = 0.0
var _used: bool = false
var _rolling: bool = false
var _base := Transform3D.IDENTITY
var _portal: PortalFX
var _portal_d: float = 0.0


static func read(text: String) -> void:
	for part in text.split(";", false):
		var kv: PackedStringArray = part.split("=")
		orders[kv[0]] = kv[1] if kv.size() > 1 else "1"


static func num(key: String, fallback: float) -> float:
	return float(str(orders[key])) if orders.has(key) else fallback


func _keys(key: String, fallback: String) -> Array[PackedFloat64Array]:
	var out: Array[PackedFloat64Array] = []
	for k in str(orders.get(key, fallback)).split(","):
		out.append(k.split_floats("/"))
	return out


func _at(keys: Array[PackedFloat64Array], t: float) -> Vector3:
	var a: PackedFloat64Array = keys[0]
	for b in keys:
		if b[0] > t:
			var u: float = smoothstep(a[0], b[0], t) if b[0] > a[0] else 0.0
			return Vector3(a[1], a[2], a[3]).lerp(Vector3(b[1], b[2], b[3]), u)
		a = b
	return Vector3(a[1], a[2], a[3])


func roll(p_game: GameManager) -> void:
	game = p_game
	process_physics_priority = -20
	var path: TrackPath = game.track.path
	var start: float = num("em", 60.0)
	_cast.append(game.player)
	_lanes[game.player] = num("lat", 0.0)
	var spots: PackedStringArray = str(orders.get("rivais", "")).split(",", false)
	var others: Array[KartController] = game.karts.filter(func(k: KartController) -> bool: return k != game.player)
	for i in others.size():
		var k: KartController = others[i]
		var ai: Node = k.get_node_or_null("KartAI")
		if ai != null:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		if i < spots.size():
			_cast.append(k)
		else:
			k.visible = false
			k.process_mode = Node.PROCESS_MODE_DISABLED
			k.global_position = Vector3(0, -200, 0)
			k.remove_from_group("karts")
	if orders.has("limpa"):
		for i in 40:
			game.track.break_obstacle(i)
	if not orders.has("caixas"):
		for box in game.track.find_children("*", "Area3D", true, false):
			if box is ItemBox:
				(box as ItemBox).visible = false
				(box as ItemBox).process_mode = Node.PROCESS_MODE_DISABLED
	for i in _cast.size():
		var k: KartController = _cast[i]
		var d: float = start
		var lat: float = float(_lanes.get(k, 0.0))
		if i > 0:
			var s: PackedFloat64Array = spots[i - 1].split_floats("/")
			d += s[0]
			lat = s[1]
			_lanes[k] = lat
		k.global_transform = Transform3D(Basis.looking_at(path.tangent_at(d), Vector3.UP), path.point_at(d) + path.right_at(d) * lat + Vector3.UP * 0.4)
		k.speed_mult = 1.0
		k.controls_locked = false
		k.speed = num("vel", 24.0)
		k.velocity = path.tangent_at(d) * k.speed
		k.refresh_path_position()
		k.power_charge = 0.0
	_cam = Camera3D.new()
	_cam.far = 900.0
	_cam.fov = num("fov", 62.0)
	add_child(_cam)
	_cam.make_current()
	if orders.has("portal"):
		_portal = PortalFX.new()
		add_child(_portal)
		_portal_d = start + num("portal", 60.0)
		_portal.transform = Transform3D(Basis.looking_at(path.tangent_at(_portal_d), Vector3.UP), path.point_at(_portal_d) + Vector3(0, 6.1, 0))
	_t = -num("antes", 0.8)


func _physics_process(delta: float) -> void:
	if _cam == null:
		return
	_t += delta
	var path: TrackPath = game.track.path
	for k in _cast:
		if k.finished or k.spin_timer > 0.0:
			continue
		var ahead: float = k.path_dist + 9.0 + absf(k.speed) * 0.35
		k.in_steer = clampf(k.angle_to(path.point_at(ahead) + path.right_at(ahead) * float(_lanes[k])) * 1.8, -1.0, 1.0)
		k.in_throttle = 1.0
		k.in_brake = 0.0
		k.in_drift = false
		k.held_item = ItemDefs.Type.NONE if k != _target() or _used else ItemDefs.Type.OVO
		k.item_rolling = false
	if orders.has("poder") and not _used and _t >= num("quando", 0.6):
		_used = true
		var who: KartController = _cast[int(num("quem", 0.0))]
		if _target() != null:
			_target().held_item = ItemDefs.Type.OVO
		who.power_id = str(orders["poder"])
		who.power_shots = PowerDefs.shots(who.power_id)
		who.use_power()
	elif _used and str(orders["poder"]) == "faisca" and _cast[0].power_shots > 0 and _t > num("quando", 0.6) + 0.7 * float(3 - _cast[0].power_shots):
		_cast[0].use_power()


func _target() -> KartController:
	return _cast[1] if _cast.size() > 1 else null


func _process(delta: float) -> void:
	if _cam == null:
		return
	if _t >= 0.0 and not _rolling:
		_rolling = true
		print("FILME JA")
	var t: float = maxf(_t, 0.0)
	if _portal != null:
		_portal.step(clampf((t - num("abre", 0.3)) / num("tempo", 2.0), 0.0, 1.0))
		for k in _cast:
			if game.track.path.signed_delta(_portal_d, k.path_dist) > 0.0 and k.visible:
				k.visible = false
	var path: TrackPath = game.track.path
	var star: KartController = _cast[int(num("foco", 0.0))]
	if not orders.has("parada") or t <= 0.0:
		var d: float = star.path_dist
		var spot := Vector3(star.global_position.x, path.floor_y(d, star.lateral), star.global_position.z)
		if _base == Transform3D.IDENTITY:
			_base.origin = spot
		spot.y = lerpf(_base.origin.y, spot.y, clampf(delta * 6.0, 0.0, 1.0))
		var fwd: Vector3 = path.tangent_at(d)
		fwd.y = 0.0
		_base = Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), spot)
	var eye: Vector3 = _at(_keys("cam", "0/0/3/-8"), t)
	var look: Vector3 = _at(_keys("olha", "0/0/1.2/3"), t)
	_cam.look_at_from_position(_base * Vector3(eye.x, eye.y, -eye.z), _base * Vector3(look.x, look.y, -look.z), Vector3.UP)
