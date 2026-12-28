class_name PathPreview
extends Control
## Mostra a foto da pista com o contorno no canto (sem foto, só o contorno).

var _pts: PackedVector3Array = PackedVector3Array()


var _photo: Texture2D


func set_points(p: PackedVector3Array, photo: Texture2D = null) -> void:
	_pts = p
	_photo = photo
	clip_contents = true
	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color(0, 0, 0, 0.35))
	if _photo != null and size.x > 1.0 and size.y > 1.0: # preenche o quadro sem deformar
		var ts: Vector2 = _photo.get_size()
		var k: float = maxf(size.x / ts.x, size.y / ts.y)
		var cut: Vector2 = size / k
		draw_texture_rect_region(_photo, area, Rect2(Vector2((ts.x - cut.x) * 0.5, (ts.y - cut.y) * 0.4), cut))
		var h: float = minf(size.y * 0.5, 150.0)
		area = Rect2(size.x - h * 1.5 - 10.0, size.y - h - 10.0, h * 1.5, h)
		draw_rect(area, Color(0, 0, 0, 0.5))
	var thick: float = clampf(area.size.y / 250.0, 0.5, 1.0)
	if _pts.size() < 3:
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in _pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var ext: Vector2 = hi - lo
	var sc: float = minf((area.size.x - 30.0 * thick) / maxf(ext.x, 1.0), (area.size.y - 30.0 * thick) / maxf(ext.y, 1.0))
	var off: Vector2 = area.position + (area.size - ext * sc) * 0.5
	var line := PackedVector2Array()
	for p in _pts:
		line.append((Vector2(p.x, p.z) - lo) * sc + off)
	line.append(line[0])
	draw_polyline(line, Color(0.05, 0.05, 0.08, 0.95), 14.0 * thick, true)
	draw_polyline(line, Color(0.95, 0.85, 0.5), 8.0 * thick, true)
	draw_circle(line[0], 9.0 * thick, Color.WHITE)
	draw_circle(line[0], 6.0 * thick, Color(0.3, 0.9, 0.4))
