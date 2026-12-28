class_name CheerScreen
extends CanvasLayer
## Depois do portal: sorteio da pista secreta e, para quem ficou do 4º lugar em diante, a escolha de
## para quem torcer. Quem acertar o vencedor ganha 1 ponto.

signal chosen(slot: int)
signal finished

const ROLL_TIME: float = 2.6

var _id: String = ""
var _finalists: Array = []
var _my_slot: int = -1
var _racing: bool = false       # este jogador é um dos três
var _limit: float = 0.0         # segundos para escolher (0 = sem pressa)
var _pick: int = -1
var _name: Label
var _hint: Label
var _clock: Label
var _row: HBoxContainer
var _go: Button
var _cards: Array[PanelContainer] = []
var _t: float = 0.0
var _landed: bool = false
var _roll_at: int = -1
var _done: bool = false


func setup(id: String, finalists: Array, my_slot: int, limit: float) -> void:
	_id = id
	_finalists = finalists
	_my_slot = my_slot
	_limit = limit
	for f: Dictionary in finalists:
		_racing = _racing or bool(f["is_player"])


func _ready() -> void:
	layer = 14
	add_child(UIStyle.gradient_bg(Color(0.16, 0.06, 0.36), Color(0.03, 0.12, 0.24)))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 22)
	add_child(margin)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	var top: Label = _center(col, "PISTA SECRETA", 30, Color(0.6, 0.95, 1.0))
	top.add_theme_constant_override("outline_size", 8)
	_name = _center(col, "", 60, UIStyle.YELLOW)
	_hint = _center(col, "Sorteando...", 24, Color.WHITE)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 22)
	_row.modulate.a = 0.0
	col.add_child(_row)
	for f: Dictionary in _finalists:
		_row.add_child(_card(f))
	_clock = _center(col, "", 24, Color(1.0, 0.85, 0.5))
	if _racing:
		_go = UIStyle.button("ENTRAR NA CORRIDA", 30, Vector2(420, 66))
		_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_go.visible = false
		_go.pressed.connect(_finish)
		col.add_child(_go)


func _center(parent: Control, text: String, size: int, color: Color) -> Label:
	var l: Label = UIStyle.label(text, size, color, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _card(f: Dictionary) -> Control:
	var card: PanelContainer = UIStyle.card(Color(0.08, 0.05, 0.16, 0.85), Color(0.45, 0.4, 0.8))
	_cards.append(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var preview := KartPreview.new()
	preview.custom_minimum_size = Vector2(300, 210)
	col.add_child(preview)
	preview.ready.connect(func() -> void: preview.set_racer(f["stats"] as RacerStats))
	var who: Label = _center(col, str(f["name"]), 26, UIStyle.YELLOW if bool(f["is_player"]) else Color.WHITE)
	who.clip_text = true
	_center(col, "%dº lugar" % int(f["place"]), 18, Color(0.8, 0.85, 1.0))
	if not _racing:
		var b: Button = UIStyle.button("TORCER", 26, Vector2(280, 58))
		b.disabled = true
		b.pressed.connect(_choose.bind(int(f["slot"])))
		b.name = "Torcer"
		col.add_child(b)
	return card


func _process(delta: float) -> void:
	_t += delta
	if not _landed:
		var u: float = clampf(_t / ROLL_TIME, 0.0, 1.0)
		var tick: int = int((1.0 - pow(1.0 - u, 2.2)) * 24.0)
		if tick != _roll_at:
			_roll_at = tick
			_name.text = str((SecretTracks.DATA[SecretTracks.IDS[tick % SecretTracks.IDS.size()]] as Dictionary)["nome"])
			AudioManager.play_sfx("tick", -6.0, 0.7 + 0.5 * u)
		if u >= 1.0:
			_land()
		return
	if _limit > 0.0:
		var left: float = maxf(_limit - _t, 0.0)
		if _racing:
			_clock.text = "A corrida começa em %d..." % ceili(left)
		elif _pick < 0:
			_clock.text = "Escolha em %d segundos" % ceili(left)
		else:
			_clock.text = "A corrida começa em %d..." % ceili(left)
		if left <= 0.0:
			_clock.text = "Preparando a pista..."


func _land() -> void:
	_landed = true
	_name.text = str((SecretTracks.DATA[_id] as Dictionary)["nome"])
	AudioManager.play_sfx("finish")
	_name.pivot_offset = _name.size * 0.5
	_name.scale = Vector2.ONE * 1.35
	var tw: Tween = create_tween()
	tw.tween_property(_name, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_row, "modulate:a", 1.0, 0.4)
	if _racing:
		_hint.text = "Você está entre os três! Uma volta só: quem vencer leva %d pontos." % Global.SECRET_PRIZE
		_go.visible = _limit <= 0.0
		if _go.visible:
			_go.grab_focus()
	else:
		_hint.text = "Escolha para quem torcer! Se ele vencer, você ganha 1 ponto."
		var first: bool = true
		for b in _row.find_children("Torcer", "Button", true, false):
			(b as Button).disabled = false
			if first:
				(b as Button).grab_focus()
			first = false


func _choose(slot: int) -> void:
	if _done:
		return
	_pick = slot
	for i in _finalists.size():
		var mine: bool = int((_finalists[i] as Dictionary)["slot"]) == slot
		_cards[i].modulate = Color.WHITE if mine else Color(0.45, 0.45, 0.5)
		var b: Button = _cards[i].find_child("Torcer", true, false) as Button
		if b != null:
			b.text = "MINHA TORCIDA!" if mine else "TORCER"
		if mine:
			_hint.text = "Você está torcendo por %s!" % str((_finalists[i] as Dictionary)["name"])
	AudioManager.play_sfx("pickup")
	chosen.emit(slot)
	if _limit <= 0.0:
		_done = true
		await get_tree().create_timer(0.9).timeout
		finished.emit()


func _finish() -> void:
	if not _done:
		_done = true
		finished.emit()
