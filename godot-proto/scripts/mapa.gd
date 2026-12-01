extends Control
class_name Mapa
## Mapa do jogo desenhado por código: mar, terra, ilha, riacho, estradas, a aldeia com a muralha, as quatro
## regiões inimigas (com nome), o cais, os chefões vivos, o objetivo da missão (piscando) e o jogador (seta).
## grande = false: minimapa no canto (centrado no jogador; tocar abre o mapa grande).
## grande = true: mapa inteiro na tela, com legenda e botão de fechar.

var jogo: Node
var grande := false
var _t := 0.0
const MUNDO_MIN := Vector2(-700, -700)   # x, z do canto de cima/esquerda do mapa grande (o norte é -z)
const MUNDO_MAX := Vector2(800, 700)
const RAIO_MINI := 140.0                 # metros mostrados no minimapa (do centro até a borda)
const CORES := {"escuridao": Color(0.3, 0.2, 0.4), "cemiterio": Color(0.4, 0.42, 0.36), "golems": Color(0.85, 0.9, 0.97), "orcs": Color(0.45, 0.6, 0.3)}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	if grande:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var fechar := Button.new()
		fechar.text = "Fechar mapa"
		fechar.focus_mode = Control.FOCUS_NONE
		fechar.add_theme_font_size_override("font_size", 22)
		fechar.anchor_left = 1.0
		fechar.anchor_right = 1.0
		fechar.offset_left = -230
		fechar.offset_right = -20
		fechar.offset_top = 20
		fechar.offset_bottom = 76
		fechar.pressed.connect(queue_free)
		add_child(fechar)
	else:
		anchor_left = 1.0
		anchor_right = 1.0
		offset_left = -190
		offset_right = -16
		offset_top = 84
		offset_bottom = 258
		gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
				jogo.abrir_mapa())

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Mundo (x, z) -> ponto na tela.
func _p(w: Vector3) -> Vector2:
	if grande:
		var area := Rect2(Vector2(40, 40), size - Vector2(80, 80))
		var esc := minf(area.size.x / (MUNDO_MAX.x - MUNDO_MIN.x), area.size.y / (MUNDO_MAX.y - MUNDO_MIN.y))
		var meio := area.position + area.size * 0.5
		var c := (MUNDO_MIN + MUNDO_MAX) * 0.5
		return meio + (Vector2(w.x, w.z) - c) * esc
	var pj: Vector3 = jogo.player.global_position
	var e := size.x * 0.5 / RAIO_MINI
	return size * 0.5 + Vector2(w.x - pj.x, w.z - pj.z) * e

func _m(metros: float) -> float:   # metros -> pixels
	return (_p(Vector3(metros, 0, 0)) - _p(Vector3.ZERO)).x

func _draw() -> void:
	if jogo == null or jogo.mundo == null:
		return
	var mu = jogo.mundo
	var fonte := get_theme_default_font()
	if grande:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.93))
	# mar e terra
	var mar := Rect2(Vector2.ZERO, size) if not grande else Rect2(_p(Vector3(MUNDO_MIN.x, 0, MUNDO_MIN.y)), _p(Vector3(MUNDO_MAX.x, 0, MUNDO_MAX.y)) - _p(Vector3(MUNDO_MIN.x, 0, MUNDO_MIN.y)))
	draw_rect(mar, Color(0.12, 0.33, 0.5))
	var t0 := _p(Vector3(-900, 0, -900))
	var t1 := _p(Vector3(mu.COSTA_X, 0, 900))
	var terra := Rect2(t0, t1 - t0)
	if grande:
		terra = terra.intersection(mar)
	draw_rect(terra, Color(0.32, 0.5, 0.28))
	draw_rect(Rect2(Vector2(t1.x - _m(10), terra.position.y), Vector2(_m(10), terra.size.y)), Color(0.85, 0.78, 0.55))   # praia
	draw_circle(_p(mu.ILHA), _m(mu.ILHA_R + 8), Color(0.85, 0.78, 0.55))
	draw_circle(_p(mu.ILHA), _m(mu.ILHA_R - 6), Color(0.36, 0.55, 0.3))
	# regiões
	for id: String in mu.REGIOES:
		var info: Dictionary = mu.REGIOES[id]
		draw_circle(_p(info.centro), _m(float(info.raio)), Color(CORES[id], 0.85))
	# riacho, estradas, cais
	draw_arc(_p(Vector3.ZERO), _m(jogo.RIO_R), 0, TAU, 64, Color(0.3, 0.6, 0.85), maxf(2.0, _m(5)))
	var cor_estrada := Color(0.75, 0.65, 0.45)
	for fim: Vector3 in [Vector3(mu.COSTA_X - 20, 0, 0), Vector3(0, 0, -275), Vector3(-275, 0, 0), Vector3(0, 0, 265)]:
		draw_line(_p(fim.normalized() * (jogo.RIO_R + 12.0)), _p(fim), cor_estrada, maxf(1.5, _m(3.4)))
	draw_line(_p(mu.CAIS_CASA), _p(mu.CAIS_CASA + Vector3(12, 0, 0)), Color(0.5, 0.35, 0.2), maxf(2.0, _m(3)))
	draw_line(_p(mu.CAIS_ILHA), _p(mu.CAIS_ILHA - Vector3(12, 0, 0)), Color(0.5, 0.35, 0.2), maxf(2.0, _m(3)))
	# aldeia e muralha
	draw_circle(_p(Vector3.ZERO), _m(jogo.MURO_R), Color(0.62, 0.55, 0.42))
	draw_arc(_p(Vector3.ZERO), _m(jogo.MURO_R), 0, TAU, 48, Color(0.35, 0.28, 0.2), maxf(1.5, _m(1.5)))
	draw_rect(Rect2(_p(Vector3(-4, 0, -31)), Vector2(_m(8), _m(7))), Color(0.2, 0.25, 0.55))   # castelo
	# nomes (só no mapa grande)
	if grande:
		for id: String in mu.REGIOES:
			var info2: Dictionary = mu.REGIOES[id]
			_texto(fonte, _p(info2.centro) + Vector2(0, -8), String(info2.nome), 15, Color.WHITE)
			_texto(fonte, _p(info2.centro) + Vector2(0, 12), String(info2.vila), 12, Color(1, 0.85, 0.6))
		_texto(fonte, _p(Vector3(0, 0, 0)) + Vector2(0, _m(jogo.MURO_R) + 16), "Aldeia", 16, Color(1, 0.95, 0.7))
		_texto(fonte, _p(mu.CAIS_CASA) + Vector2(0, -12), "Cais", 12, Color.WHITE)
		_texto(fonte, Vector2(size.x * 0.5, 30), "MAPA DO REINO", 26, Color(1, 0.85, 0.5))
		_texto(fonte, Vector2(size.x * 0.5, size.y - 18), "▲ você    ✖ chefões vivos    ◎ objetivo da missão", 14, Color(0.85, 0.85, 0.9))
	# chefões vivos
	for c: Array in mu._chefes:
		var e = c[0]
		if is_instance_valid(e) and not e._dead:
			var q := _p(e.global_position)
			var r := 5.0 if grande else 4.0
			draw_line(q - Vector2(r, r), q + Vector2(r, r), Color(1, 0.25, 0.2), 2.5)
			draw_line(q - Vector2(r, -r), q + Vector2(r, -r), Color(1, 0.25, 0.2), 2.5)
	# objetivo da missão (piscando)
	var obj = jogo.objetivo_mapa()
	if obj != null:
		var o := _p(obj)
		var pulso := 6.0 + 4.0 * (0.5 + 0.5 * sin(_t * 5.0))
		if not grande:   # fora do minimapa: seta na borda apontando para ele
			var meio := size * 0.5
			var d := o - meio
			if d.length() > size.x * 0.45:
				o = meio + d.normalized() * size.x * 0.43
		draw_arc(o, pulso, 0, TAU, 24, Color(1.0, 0.85, 0.2), 2.5)
		draw_circle(o, 3.0, Color(1.0, 0.85, 0.2))
	# jogador: seta na direção em que olha
	var pj: Vector3 = jogo.player.global_position
	var fr: Vector3 = jogo.player.global_basis.z
	var a := Vector2(fr.x, fr.z).normalized()
	var lado := Vector2(-a.y, a.x)
	var c0 := _p(pj)
	var tam := 10.0 if grande else 8.0
	draw_colored_polygon(PackedVector2Array([c0 + a * tam, c0 - a * tam * 0.6 + lado * tam * 0.6, c0 - a * tam * 0.3, c0 - a * tam * 0.6 - lado * tam * 0.6]), Color(1, 1, 1))
	if not grande:   # moldura do minimapa
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.8, 0.45, 0.85), false, 2.0)
		_texto(fonte, Vector2(size.x * 0.5, size.y - 6), "MAPA", 11, Color(1, 1, 1, 0.8))

func _texto(f: Font, centro: Vector2, s: String, tam: int, cor: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(f, centro - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.85))
	draw_string(f, centro - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
