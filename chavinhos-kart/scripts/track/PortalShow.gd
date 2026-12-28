class_name PortalShow
extends Node3D
## Cena do fim da corrida (Copa e Online): os três primeiros passam pela chegada filmados de lado,
## param, a fenda se abre e eles entram no portal, também filmados de lado.

signal finished

const LENGTH: float = 10.4
const STOP_AT: float = 2.9     # os karts param
const OPEN_FROM: float = 3.2   # a rachadura aparece
const OPEN_TIME: float = 3.0
const ENTER_FROM: float = 7.0  # o primeiro arranca
const PORTAL_D: float = 27.0   # metros depois da linha

var _path: TrackPath
var _cam: Camera3D
var _portal: PortalFX
var _karts: Array[KartVisuals] = []
var _gone: Array[bool] = [false, false, false]
var _flash: ColorRect
var _title: Label
var _began: int = 0
var _last: float = 0.0
var _side: float = 1.0
var _said: Dictionary = {}
var _over: bool = false


func play(path: TrackPath, racers: Array) -> void:
	_path = path
	for i in racers.size():
		var v := KartVisuals.new()
		add_child(v)
		v.build((racers[i] as Dictionary)["stats"] as RacerStats)
		_karts.append(v)
	_portal = PortalFX.new()
	add_child(_portal)
	_portal.transform = Transform3D(Basis.looking_at(_path.tangent_at(PORTAL_D), Vector3.UP), _path.point_at(PORTAL_D) + Vector3(0, 6.1, 0))
	_cam = Camera3D.new()
	_cam.far = 900.0
	_cam.fov = 58.0
	add_child(_cam)
	_cam.make_current()
	# filma do lado de fora da curva: a pista abre a vista em vez de tapar
	_side = -signf(_path.turn_signed(0.0, 40.0))
	if _side == 0.0:
		_side = 1.0
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	for top: bool in [true, false]: # tarjas de cinema
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_bottom = 62.0 if top else 0.0
		bar.offset_top = 0.0 if top else -62.0
		layer.add_child(bar)
	_title = UIStyle.label("", 46, UIStyle.YELLOW, 12)
	_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_top = -150.0
	_title.offset_bottom = -76.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_title)
	_flash = ColorRect.new()
	_flash.color = Color(0.85, 0.9, 1.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_began = Time.get_ticks_msec()
	_step(0.0, 0.0)


func _process(_delta: float) -> void:
	if _path == null or _over:
		return
	# se o aparelho engasgar, a cena espera em vez de pular
	var now: int = Time.get_ticks_msec()
	var dt: float = clampf(float(now - _began) / 1000.0, 0.0, 0.12)
	_began = now
	var t: float = _last + dt
	_last = t
	_step(t, dt)
	if t >= LENGTH:
		_over = true
		finished.emit()


func _spot(d: float, lat: float, y: float) -> Vector3:
	return _path.point_at(d) + _path.right_at(d) * lat + Vector3(0, y, 0)


## Onde cada kart está em cada momento: chega embalado, para e depois arranca para o portal.
func _kart_d(i: int, t: float) -> float:
	var stop: float = 9.0 - 2.4 * float(i)
	if t < STOP_AT:
		var u: float = t / STOP_AT
		return lerpf(-46.0 - 7.0 * float(i), stop, 1.0 - pow(1.0 - u, 1.7))
	var go: float = t - ENTER_FROM - 0.62 * float(i)
	return stop + (4.0 * go + 9.0 * go * go if go > 0.0 else 0.0)


func _step(t: float, dt: float) -> void:
	var mid := Vector3.ZERO
	for i in _karts.size():
		var d: float = _kart_d(i, t)
		var v: KartVisuals = _karts[i]
		var lat: float = [-3.0, 0.4, 3.6][i] * (1.0 - smoothstep(12.0, PORTAL_D, d))
		var speed: float = (d - _kart_d(i, maxf(t - 0.05, 0.0))) / 0.05 if t > 0.05 else 28.0
		mid += _spot(d, lat, 0.0) / float(_karts.size())
		var suck: float = clampf((d - PORTAL_D + 5.0) / 5.0, 0.0, 1.0)
		v.transform = Transform3D(Basis.looking_at(_path.tangent_at(d), Vector3.UP), _spot(d, lat, 0.05 + suck * suck * 3.4))
		v.scale = Vector3(1.0 - suck * 0.35, 1.0 - suck * 0.35, 1.0 + suck * 0.7)
		if d >= PORTAL_D and not _gone[i]:
			_gone[i] = true
			v.visible = false
			_flash.color.a = 0.55
			AudioManager.play_sfx("portal_entra", 0.0, 1.0 + 0.12 * float(i))
		if v.visible:
			v.update_visuals(dt, speed, 0.0, false, 0.0, 0, t > ENTER_FROM + 0.62 * float(i), false, false, 30.0)
	_portal.step(clampf((t - OPEN_FROM) / OPEN_TIME, 0.0, 1.0))
	_flash.color.a = move_toward(_flash.color.a, 0.0, dt * 2.6)
	if t > LENGTH - 0.5:
		_flash.color.a = clampf((t - LENGTH + 0.5) / 0.4, 0.0, 1.0)
	_say(t)
	# ---- câmera
	var eye: Vector3
	var look: Vector3
	if t < STOP_AT: # de lado, na linha de chegada
		var u: float = smoothstep(0.0, 1.0, t / STOP_AT)
		eye = _spot(lerpf(2.5, 8.0, u), _side * 8.8, 1.6)
		look = mid + Vector3(0, 1.1, 0)
		_cam.fov = lerpf(62.0, 66.0, u)
	elif t < ENTER_FROM - 0.4: # a fenda se abre: os karts em primeiro plano, de lado, e o portal ao fundo
		var u: float = smoothstep(0.0, 1.0, (t - STOP_AT) / 1.3)
		eye = _spot(8.0, _side * 8.8, 1.6).lerp(_spot(1.6, _side * 9.2, 2.6), u)
		look = (mid + Vector3(0, 1.1, 0)).lerp(_spot(PORTAL_D - 7.0, -_side * 1.0, 3.9), u)
		_cam.fov = 66.0
	else: # de lado, na boca do portal
		var u: float = smoothstep(0.0, 1.0, (t - ENTER_FROM + 0.4) / 2.6)
		eye = _spot(PORTAL_D - lerpf(12.5, 10.5, u), _side * 12.3, 2.4)
		look = _spot(PORTAL_D - lerpf(6.0, 1.0, u), 0.0, lerpf(3.0, 5.2, u))
		_cam.fov = 74.0
	if t > OPEN_FROM and t < OPEN_FROM + 2.2:
		look += Vector3(randf_range(-0.09, 0.09), randf_range(-0.09, 0.09), 0.0)
	_cam.look_at_from_position(eye, look, Vector3.UP)


func _say(t: float) -> void:
	for cue: Array in [[0.0, "", "finish"], [OPEN_FROM, "UMA FENDA NO TEMPO!", "portal_abre"], [ENTER_FROM - 0.3, "", "boost"]]:
		if t >= float(cue[0]) and not _said.has(cue[0]):
			_said[cue[0]] = true
			_title.text = str(cue[1])
			AudioManager.play_sfx(str(cue[2]))
