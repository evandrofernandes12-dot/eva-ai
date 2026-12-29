class_name FaceBooth
extends Control
## Cabine de fotos (só no ensaio --ensaio=rostos): mostra o rosto dos 12 pilotos em uma grade de 6 x 2.
## As fotos recortadas ficam em assets/pilotos/<id>.png e aparecem no mapa da corrida.

const CELL: float = 210.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	for i in Global.racers.size():
		_photo(Global.racers[i], Vector2(float(i % 6), float(i / 6)) * CELL)
	print("ROSTOS prontos")


func _photo(stats: RacerStats, at: Vector2) -> void:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.position = at
	box.size = Vector2(CELL, CELL)
	add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = stats.body_color.lerp(Color(0.95, 0.9, 0.75), 0.45)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.9
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 155.0, 0.0)
	view.add_child(sun)
	var kart := KartVisuals.new()
	view.add_child(kart)
	kart.build(stats)
	var head: Vector3 = kart.head_position()
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 30.0
	view.add_child(cam)
	cam.look_at_from_position(head + Vector3(0.7, 0.25, -2.6), head + Vector3(0, 0.05, 0), Vector3.UP)
