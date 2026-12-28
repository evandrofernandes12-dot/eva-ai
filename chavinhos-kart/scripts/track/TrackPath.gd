class_name TrackPath
extends RefCounted
## Linha central fechada da pista. Usada por IA, progresso de volta, minimapa e detecção de off-road.

var points: PackedVector3Array = PackedVector3Array()
var tangents: PackedVector3Array = PackedVector3Array()
var cum: PackedFloat32Array = PackedFloat32Array() # distância acumulada até cada ponto (cum[count] = comprimento)
var length: float = 0.0
var half_width: float = 9.0
var wall_limit: float = 0.0 # distância do centro até o muro (0 = sem limite)
var count: int = 0
var gravity: float = 1.0 # 1 = normal; menos que isso deixa os pulos mais longos

## Elementos da pista (iguais em todos os aparelhos: dependem só do traçado).
const RAMP_LENGTH: float = 8.0
const RAMP_HEIGHT: float = 1.5
const PAD_LENGTH: float = 6.0
const PAD_HALF_WIDTH: float = 2.4
var ramps: Array[float] = []       # distância onde cada rampa começa
var pads: Array[Dictionary] = []   # faixas de turbo: { d, lat }

## Tobogã: sobe por uma rampa longa de madeira, passa pelo topo e desce escorregando com ondinhas.
const SLIDE_UP: float = 34.0
const SLIDE_TOP: float = 8.0
const SLIDE_DOWN: float = 58.0
const SLIDE_LENGTH: float = 100.0
const SLIDE_HEIGHT: float = 5.5
var slide: float = -1.0            # distância onde o tobogã começa (-1 = não tem)
var obstacles: Array[Dictionary] = [] # { d, lat, r, kind }: kind = índice na lista da pista
var box_dists: Array[float] = []   # onde ficam as caixas de item

## Perigos das pistas secretas (ver SecretTracks). Seguem só o relógio da corrida, então são
## iguais em todos os aparelhos: { vis, ef, d, len, lat, half, per, fase, de, ate, lado }.
var hazards: Array = []
var clock: float = 0.0


func _init(pts: PackedVector3Array, p_half_width: float) -> void:
	points = pts
	half_width = p_half_width
	count = pts.size()
	cum.resize(count + 1)
	tangents.resize(count)
	var acc: float = 0.0
	for i in count:
		cum[i] = acc
		var nxt: Vector3 = points[(i + 1) % count]
		var seg: Vector3 = nxt - points[i]
		seg.y = 0.0
		acc += seg.length()
		tangents[i] = seg.normalized()
	cum[count] = acc
	length = acc


## Localiza a posição na pista. hint = índice anterior (busca local); -1 = busca global.
## Retorna { idx: int, dist: float, lateral: float } — lateral > 0 = lado direito.
func locate(pos: Vector3, hint: int = -1) -> Dictionary:
	var best: Dictionary = _search(pos, hint)
	if hint >= 0 and float(best["d2"]) > 3600.0:
		best = _search(pos, -1) # teleportado/perdido: busca global
	return best


func _search(pos: Vector3, hint: int) -> Dictionary:
	var best_d2: float = INF
	var best_i: int = 0
	var best_t: float = 0.0
	var best_lat: float = 0.0
	var start: int = 0 if hint < 0 else hint - 14
	var steps: int = count if hint < 0 else 29
	for k in steps:
		var i: int = posmod(start + k, count)
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % count]
		var ab: Vector3 = b - a
		ab.y = 0.0
		var ap: Vector3 = pos - a
		ap.y = 0.0
		var denom: float = maxf(ab.length_squared(), 0.0001)
		var t: float = clampf(ap.dot(ab) / denom, 0.0, 1.0)
		var closest: Vector3 = a + ab * t
		var off: Vector3 = pos - closest
		off.y = 0.0
		var d2: float = off.length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best_i = i
			best_t = t
			best_lat = off.dot(tangents[i].cross(Vector3.UP))
	var seg_len: float = cum[best_i + 1] - cum[best_i]
	return {
		"idx": best_i,
		"dist": cum[best_i] + best_t * seg_len,
		"lateral": best_lat,
		"d2": best_d2,
	}


func _index_at(d: float) -> int:
	return clampi(cum.bsearch(d, false) - 1, 0, count - 1)


func _wrap(d: float) -> float:
	return fposmod(d, length)


func point_at(d: float) -> Vector3:
	var dd: float = _wrap(d)
	var i: int = _index_at(dd)
	var seg_len: float = maxf(cum[i + 1] - cum[i], 0.0001)
	var t: float = (dd - cum[i]) / seg_len
	return points[i].lerp(points[(i + 1) % count], t)


func tangent_at(d: float) -> Vector3:
	var dd: float = _wrap(d)
	var i: int = _index_at(dd)
	var j: int = (i + 1) % count
	var seg_len: float = maxf(cum[i + 1] - cum[i], 0.0001)
	var t: float = (dd - cum[i]) / seg_len
	return tangents[i].lerp(tangents[j], t).normalized()


func right_at(d: float) -> Vector3:
	return tangent_at(d).cross(Vector3.UP)


## Diferença com sinal entre duas distâncias ao longo da pista, em [-length/2, length/2].
func signed_delta(from_d: float, to_d: float) -> float:
	return fposmod(to_d - from_d + length * 0.5, length) - length * 0.5


## Ângulo com sinal: positivo = curva para a direita.
func turn_signed(d: float, ahead: float) -> float:
	return -tangent_at(d).signed_angle_to(tangent_at(d + ahead), Vector3.UP)


## Altura do piso (só as rampas saem do zero).
func surface_y(d: float) -> float:
	for r in ramps:
		var along: float = signed_delta(r, d)
		if along > 0.0 and along < RAMP_LENGTH:
			return along / RAMP_LENGTH * RAMP_HEIGHT
	if slide >= 0.0:
		return slide_height(signed_delta(slide, d))
	return 0.0


## Altura do piso levando em conta o lado: fora do asfalto não há rampa nem tobogã.
func floor_y(d: float, lat: float) -> float:
	return surface_y(d) if absf(lat) < half_width + 0.5 else 0.0


static func slide_height(along: float) -> float:
	if along <= 0.0 or along >= SLIDE_LENGTH:
		return 0.0
	if along < SLIDE_UP:
		return SLIDE_HEIGHT * smoothstep(0.0, 1.0, along / SLIDE_UP)
	if along < SLIDE_UP + SLIDE_TOP:
		return SLIDE_HEIGHT
	var t: float = (along - SLIDE_UP - SLIDE_TOP) / SLIDE_DOWN
	return SLIDE_HEIGHT * (1.0 - smoothstep(0.0, 1.0, t)) + 0.28 * sin(t * TAU * 3.0) * sin(t * PI)


## Dá para reaparecer aqui (Mini-Portal)? Longe de rampas, tobogã, pedras e buracos.
func is_landing(d: float) -> bool:
	if on_slide(d, 12.0, 4.0) or obstacle_near(d, 10.0):
		return false
	for r in ramps:
		var gap: float = signed_delta(r, d)
		if gap > -10.0 and gap < RAMP_LENGTH + 4.0:
			return false
	for h: Dictionary in hazards:
		var ahead: float = signed_delta(d, float(h["d"]))
		if ahead > -float(h["len"]) - 2.0 and ahead < 9.0:
			return false
	return true


## Está no tobogã (ou a menos de `before` metros dele)?
func on_slide(d: float, before: float = 0.0, after: float = 0.0) -> bool:
	if slide < 0.0:
		return false
	var along: float = signed_delta(slide, d)
	return along > -before and along < SLIDE_LENGTH + after


## Faixa livre de obstáculos perto de d (para recolocar o kart na pista).
func safe_lane(d: float) -> float:
	for o in obstacles:
		var gap: float = signed_delta(d, float(o["d"]))
		if gap > -5.0 and gap < 14.0 and absf(float(o["lat"])) < float(o["r"]) + 1.8:
			return 5.0 if float(o["lat"]) <= 0.0 else -5.0
	return 0.0


## Lado livre (-1 ou 1) para contornar o obstáculo ou a ponta de mureta logo à frente (0 = nada à frente).
func way_around(d: float, lat: float) -> float:
	for o in obstacles:
		var gap: float = signed_delta(d, float(o["d"]))
		if gap > 0.0 and gap < 4.5 and absf(lat - float(o["lat"])) < float(o["r"]) + 1.6:
			return 1.0 if lat >= float(o["lat"]) else -1.0
	if slide >= 0.0:
		var gap: float = signed_delta(d, slide)
		if gap > 0.0 and gap < 4.0 and absf(absf(lat) - half_width - 0.45) < 2.0:
			return signf(lat) * (1.0 if absf(lat) > half_width + 0.45 else -1.0)
	return 0.0


func obstacle_near(d: float, distance: float) -> bool:
	for o in obstacles:
		var gap: float = signed_delta(d, float(o["d"]))
		if gap > -2.0 and gap < distance:
			return true
	return false


## Escolhe os trechos mais retos para a rampa e as faixas de turbo, longe da largada e das caixas.
func place_features(boxes: Array[float], pad_count: int) -> void:
	box_dists = boxes
	_place_slide()
	var spots: Array[Vector2] = [] # x = distância, y = quanto o trecho é curvo
	var d: float = 45.0
	while d < length - 80.0:
		var bend: float = maxf(turn_angle(d - 15.0, 25.0), maxf(turn_angle(d + 8.0, 26.0), turn_angle(d + 34.0, 26.0)))
		spots.append(Vector2(d, bend))
		d += 3.0
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for s in spots:
		if ramps.size() >= 3 or (not ramps.is_empty() and s.y > 0.6):
			break
		var far: bool = _clear_of_boxes(s.x, 14.0, 42.0) and not on_slide(s.x, 60.0, 30.0)
		for r in ramps:
			far = far and absf(signed_delta(r, s.x)) > 110.0
		if far:
			ramps.append(s.x)
	var lanes: Array[float] = [-4.0, 4.0, 0.0]
	for s in spots:
		if pads.size() >= pad_count:
			break
		var ok: bool = _clear_of_boxes(s.x, 12.0, 12.0) and not on_slide(s.x, 30.0, 20.0)
		for r in ramps:
			ok = ok and absf(signed_delta(r, s.x)) > 60.0
		for p in pads:
			ok = ok and absf(signed_delta(float(p["d"]), s.x)) > 90.0
		if ok:
			pads.append({"d": s.x, "lat": lanes[pads.size() % lanes.size()]})


## O tobogã fica no trecho mais reto de 100 m, longe da largada.
func _place_slide() -> void:
	var best: float = INF
	var d: float = 50.0
	while d < length - SLIDE_LENGTH - 60.0:
		var bend: float = 0.0
		for k in 5:
			bend = maxf(bend, turn_angle(d + 18.0 * float(k) - 5.0, 24.0))
		if bend < best:
			best = bend
			slide = d
		d += 4.0


## Obstáculos com colisão: sempre sobra um caminho largo, e nunca logo depois de uma rampa ou curva fechada.
func place_obstacles(kinds: int, radius: float) -> void:
	var lanes: Array[float] = [-4.6, 4.6, 0.0, -6.2, 5.6, 1.8, -2.4]
	var d: float = 75.0
	while d < length - 70.0:
		var ok: bool = _clear_of_boxes(d, 11.0, 13.0) and not on_slide(d, 34.0, 22.0) and turn_angle(d - 22.0, 34.0) < 0.75
		for r in ramps:
			var gap: float = signed_delta(r, d)
			ok = ok and (gap < -34.0 or gap > 44.0)
		for p in pads:
			var gap2: float = signed_delta(float(p["d"]), d)
			ok = ok and (gap2 < -12.0 or gap2 > 24.0)
		if not ok:
			d += 5.0
			continue
		var n: int = obstacles.size()
		obstacles.append({"d": d, "lat": clampf(lanes[n % lanes.size()], -half_width + 2.0, half_width - 2.0), "r": radius, "kind": n % kinds})
		d += 38.0 + 11.0 * float(n % 3)


func _clear_of_boxes(d: float, before: float, after: float) -> bool:
	for b in box_dists:
		var gap: float = signed_delta(d, b)
		if gap > -before and gap < after:
			return false
	return true


## Ângulo (rad) de curva entre a posição d e d + ahead — usado pela IA para frear.
func turn_angle(d: float, ahead: float) -> float:
	var t0: Vector3 = tangent_at(d)
	var t1: Vector3 = tangent_at(d + ahead)
	return absf(t0.signed_angle_to(t1, Vector3.UP))


# ===================================================================== perigos (pistas secretas)

## Fração (0 a 1) do ciclo do perigo no instante t.
func hazard_phase(h: Dictionary, t: float) -> float:
	return fposmod(t / float(h["per"]) + float(h["fase"]), 1.0)


func hazard_live(h: Dictionary, t: float) -> bool:
	var f: float = hazard_phase(h, t)
	return f >= float(h["de"]) and f <= float(h["ate"])


## Posição lateral do perigo: fantasma, bala, comilão e trem atravessam a pista.
func hazard_lat(h: Dictionary, t: float) -> float:
	match str(h["vis"]):
		"fantasma", "comilao":
			return sin(hazard_phase(h, t) * TAU) * 6.2
		"bala":
			return lerpf(-17.0, 17.0, hazard_phase(h, t))
		"trem":
			return lerpf(-75.0, 75.0, hazard_phase(h, t))
	return float(h["lat"])


## O perigo pega quem estiver em (d, lat) no instante t?
func hazard_hits(h: Dictionary, t: float, d: float, lat: float, margin: float = 0.0) -> bool:
	var along: float = signed_delta(float(h["d"]), d)
	if along < -margin or along > float(h["len"]) + margin or not hazard_live(h, t):
		return false
	return absf(lat - hazard_lat(h, t)) < float(h["half"]) + margin
