class_name TrophyRoom
extends CanvasLayer
## Sala de troféus: um troféu para cada pista secreta, ganhos nas corridas online e guardados para sempre.

const GAP: float = 3.6

var _view: SubViewport
var _cam: Camera3D
var _stands: Array[Node3D] = []
var _at: int = 0
var _x: float = 0.0
var _name: Label
var _count: Label
var _t: float = 0.0
var _drag: float = 0.0


func _ready() -> void:
	layer = 30
	add_child(UIStyle.gradient_bg(Color(0.14, 0.07, 0.3), Color(0.05, 0.03, 0.1)))
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	holder.add_child(_view)
	_build_room()
	var top: Label = UIStyle.label("SALA DE TROFÉUS", 46, UIStyle.YELLOW, 12)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 18.0
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(top)
	_name = UIStyle.label("", 38, Color.WHITE, 10)
	_name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name.offset_top = -150.0
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	_count = UIStyle.label("", 24, Color(0.75, 0.95, 1.0), 7)
	_count.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_count.offset_top = -98.0
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_count)
	var back: Button = UIStyle.button("VOLTAR", 24, Vector2(190, 56))
	back.position = Vector2(24, 20)
	back.pressed.connect(queue_free)
	add_child(back)
	for dir: int in [-1, 1]:
		var b: Button = UIStyle.button("<" if dir < 0 else ">", 40, Vector2(84, 110))
		b.anchor_left = 0.0 if dir < 0 else 1.0
		b.anchor_right = b.anchor_left
		b.anchor_top = 0.5
		b.anchor_bottom = 0.5
		b.offset_left = 24.0 if dir < 0 else -108.0
		b.offset_right = 108.0 if dir < 0 else -24.0
		b.offset_top = -55.0
		b.offset_bottom = 55.0
		b.pressed.connect(_move.bind(dir))
		add_child(b)
	back.grab_focus()
	# começa pelo primeiro troféu já conquistado
	for i in SecretTracks.IDS.size():
		if Save.secret_trophies(SecretTracks.IDS[i]) > 0:
			_at = i
			break
	_x = float(_at) * GAP
	_label()


func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.04, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.65, 1.0)
	env.ambient_light_energy = 0.55
	TrackBase.polish(env)
	var we := WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	_view.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_view.add_child(_cam)
	var room := Node3D.new()
	_view.add_child(room)
	ProcMesh.box(room, Vector3(80, 0.4, 14), Vector3(14, -0.2, 0), Color(0.3, 0.17, 0.4), Vector3.ZERO, 0.35)
	ProcMesh.box(room, Vector3(80, 12, 0.4), Vector3(14, 6, -4.0), Color(0.22, 0.12, 0.34), Vector3.ZERO, 0.9)
	for i in SecretTracks.IDS.size():
		var x: float = float(i) * GAP
		ProcMesh.cyl(room, 1.35, 0.9, Vector3(x, 0.45, 0), Color(0.95, 0.9, 1.0), Vector3.ZERO, 1.2, 0.3)
		ProcMesh.cyl(room, 1.24, 0.08, Vector3(x, 0.93, 0), Color(1.0, 0.8, 0.25), Vector3.ZERO, -1.0, 0.25, 0.8)
		var stand := Node3D.new()
		stand.position = Vector3(x, 0.97, 0)
		_view.add_child(stand)
		_stands.append(stand)
		var t: Node3D = SecretLib.model("trofeus", "trofeu_" + SecretTracks.IDS[i])
		if t == null:
			continue
		t.position = Vector3.ZERO
		stand.add_child(t)
		if Save.secret_trophies(SecretTracks.IDS[i]) <= 0:
			_shade(t)
	ProcMesh.merge_meshes(room)


## Troféu que ainda não foi ganho: só a silhueta.
func _shade(node: Node) -> void:
	for c in node.get_children():
		_shade(c)
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = ProcMesh.mat(Color(0.11, 0.08, 0.19), 0.8)


func _move(dir: int) -> void:
	_at = posmod(_at + dir, SecretTracks.IDS.size())
	_label()


func _label() -> void:
	var id: String = SecretTracks.IDS[_at]
	var n: int = Save.secret_trophies(id)
	_name.text = str((SecretTracks.DATA[id] as Dictionary)["nome"])
	_name.modulate = Color.WHITE if n > 0 else Color(0.65, 0.62, 0.75)
	_count.text = ("Conquistado %d %s!" % [n, "vez" if n == 1 else "vezes"]) if n > 0 else "Vença esta corrida secreta no modo online para ganhar"


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_drag += (event as InputEventScreenDrag).relative.x
		if absf(_drag) > 110.0:
			_move(-1 if _drag > 0.0 else 1)
			_drag = 0.0
	elif event is InputEventScreenTouch:
		_drag = 0.0
	elif event.is_action_pressed("ui_cancel"):
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	_x = lerpf(_x, float(_at) * GAP, clampf(delta * 6.0, 0.0, 1.0))
	_cam.look_at_from_position(Vector3(_x, 3.0, 7.6), Vector3(_x, 2.15, 0), Vector3.UP)
	for i in _stands.size():
		_stands[i].rotation.y = sin(_t * 0.7 + float(i)) * 0.45 if i != _at else _t * 0.7
