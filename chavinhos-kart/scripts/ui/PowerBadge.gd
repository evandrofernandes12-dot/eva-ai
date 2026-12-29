class_name PowerBadge
extends Control
## Medidor do poder: rosto do piloto com um anel que enche. Cheio, ele acende.
## No computador fica no painel (tecla Q); no toque o mesmo desenho vai no botão PODER.

var kart: KartController


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if kart == null:
		return
	var r: float = minf(size.x, size.y) * 0.5 - 6.0
	paint(self, size * 0.5, r, kart)
	var at := size * 0.5 + Vector2(r, r) * 0.7
	draw_circle(at, 15.0, Color(0.08, 0.05, 0.02))
	draw_circle(at, 13.0, Color(1, 1, 1, 0.95))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, at + Vector2(-7.0, 7.0), "Q", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.12, 0.06, 0.0))


static func paint(on: CanvasItem, c: Vector2, r: float, k: KartController, down: bool = false) -> void:
	var tint: Color = PowerDefs.color(k.power_id)
	var full: bool = k.power_ready()
	if full: # aura que respira
		var beat: float = 0.5 if UIStyle.calm() else 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
		on.draw_circle(c, r + 5.0 + 3.0 * beat, Color(tint.lightened(0.3), 0.3 + 0.25 * beat))
	on.draw_circle(c, r, Color(0.08, 0.05, 0.02, 0.75))
	on.draw_circle(c, r - 9.0, tint if full else Color(0.25, 0.22, 0.2, 0.8))
	var pic: Texture2D = HUDController.face(k.power_id)
	if pic != null:
		var side: float = (r - 10.0) * 2.0
		on.draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false,
			Color.WHITE if full else Color(0.5, 0.5, 0.55))
	on.draw_arc(c, r - 5.0, 0.0, TAU, 48, Color(1, 1, 1, 0.22), 8.0, true)
	var amount: float = 1.0 if full else clampf(k.power_charge, 0.0, 1.0)
	if amount > 0.01:
		on.draw_arc(c, r - 5.0, -PI * 0.5, -PI * 0.5 + TAU * amount, 48, Color(1.0, 0.9, 0.35) if full else tint, 8.0, true)
	if down:
		on.draw_circle(c, r, Color(1, 1, 1, 0.3))
	var many: int = PowerDefs.shots(k.power_id)
	if many > 1 and full: # quantos usos sobram
		for i in many:
			var p: Vector2 = c + Vector2((float(i) - float(many - 1) * 0.5) * 20.0, r - 6.0)
			on.draw_circle(p, 9.0, Color(0.08, 0.05, 0.02))
			on.draw_circle(p, 6.5, Color(0.85, 0.5, 1.0) if i < k.power_shots else Color(0.35, 0.32, 0.36))
