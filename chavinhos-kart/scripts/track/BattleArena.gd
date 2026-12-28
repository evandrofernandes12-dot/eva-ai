class_name BattleArena
extends TrackBase
## Cemitério de Naves: arena circular da Batalha de Balões, com destroços de naves e ossos de dinossauro.

const ARENA_RADIUS: float = 72.0
const NEON: Color = Color(0.25, 0.9, 1.0)


func _init_theme() -> void:
	solid_scenery = true
	track_title = "CEMITÉRIO DE NAVES"
	ground_color = Color(0.34, 0.33, 0.4)
	ground_tex = "pedra.jpg"
	ground_meters = 10.0
	ground_tint = Color(0.72, 0.68, 0.82)
	wall_tex = "n_metal.jpg"
	wall_colors = [Color(0.6, 0.63, 0.7), Color(0.72, 0.4, 0.22)]
	wall_height = 3.0
	green_is_leaf = false
	sky_top = Color(0.02, 0.015, 0.06)
	sky_horizon = Color(0.2, 0.1, 0.28)
	sun_color = Color(1.0, 0.9, 0.8)
	sun_energy = 1.1
	ambient_color = Color(0.62, 0.58, 0.8)
	ambient_energy = 0.6
	dust_color = Color(0.6, 0.56, 0.66, 0.8)
	road_half_width = 1000.0


## Só usada pelo minimapa (aro da arena).
func _make_centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 120:
		var t: float = TAU * float(i) / 120.0
		pts.append(Vector3((ARENA_RADIUS - 4.0) * cos(t), 0.0, (ARENA_RADIUS - 4.0) * sin(t)))
	return pts


func _build_road() -> void:
	for r: float in [20.0, 45.0, 68.0]:
		ProcMesh.torus(self, r - 0.4, r + 0.4, Vector3(0, 0.1, 0), NEON).material_override = ProcMesh.mat(NEON, 0.3, 0.0, 1.0)


func _build_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = 2
	add_child(body)
	var segs: int = 96
	var sts: Array[SurfaceTool] = []
	for c in wall_colors:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	for i in segs:
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var a := Vector3(cos(a0), 0, sin(a0)) * (ARENA_RADIUS + 1.0)
		var b := Vector3(cos(a1), 0, sin(a1)) * (ARENA_RADIUS + 1.0)
		var n: Vector3 = -a.normalized()
		var st: SurfaceTool = sts[(i / 4) % sts.size()]
		_quad(st, a + Vector3(0, -0.1, 0), a + Vector3(0, wall_height, 0), b + Vector3(0, wall_height, 0), b + Vector3(0, -0.1, 0), n)
	for k in sts.size():
		var mesh: ArrayMesh = sts[k].commit()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _two_sided(ProcMesh.tex_mat(wall_tex, _boost(wall_colors[k]), 4.0, 0.85))
		body.add_child(mi)
		var shape := CollisionShape3D.new()
		var concave: ConcavePolygonShape3D = mesh.create_trimesh_shape() as ConcavePolygonShape3D
		concave.backface_collision = true
		shape.shape = concave
		body.add_child(shape)


func _build_start_line() -> void:
	pass


func _build_item_boxes() -> void:
	var scene: PackedScene = load("res://scenes/items/ItemBox.tscn") as PackedScene
	if scene == null:
		return
	var holder := Node3D.new()
	holder.name = "ItemBoxes"
	add_child(holder)
	for ring: float in [24.0, 50.0]:
		var count: int = 5 if ring < 30.0 else 7
		for i in count:
			var a: float = TAU * (float(i) + (0.5 if ring > 30.0 else 0.0)) / float(count)
			var box: Node3D = scene.instantiate() as Node3D
			holder.add_child(box)
			box.global_position = Vector3(cos(a) * ring, 0, sin(a) * ring)


func _compute_grid() -> void:
	start_transforms.clear()
	for slot in Global.TOTAL_RACERS:
		var a: float = TAU * float(slot) / float(Global.TOTAL_RACERS)
		var pos := Vector3(cos(a) * 52.0, 0.25, sin(a) * 52.0)
		start_transforms.append(Transform3D(Basis.looking_at(-pos.normalized(), Vector3.UP), pos))


func _build_scenery() -> void:
	# nave caída no meio + pilhas de sucata (obstáculos com colisão)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	add_child(body)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 9.0
	cyl.height = 4.0
	cs.shape = cyl
	cs.position = Vector3(0, 2.0, 0)
	body.add_child(cs)
	ProcMesh.cyl(root, 9.0, 1.4, Vector3(0, 0.7, 0), Color(0.42, 0.4, 0.48), Vector3.ZERO, 8.4, 0.95)
	FendaScenery.wreck(root, Vector3(0, 1.6, 0.5), Vector3(0.6, 0, -1), 1.5, Color(0.85, 0.3, 0.16), NEON)
	for i in 4:
		var a: float = TAU * (float(i) + 0.5) / 4.0
		var p := Vector3(cos(a) * 36.0, 0.0, sin(a) * 36.0)
		var pb := StaticBody3D.new()
		pb.collision_layer = 2
		pb.position = p
		add_child(pb)
		var pcs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.0, 5.0, 5.0)
		pcs.shape = box
		pcs.position = Vector3(0, 2.5, 0)
		pb.add_child(pcs)
		var paint: Color = [Color(0.85, 0.5, 0.15), Color(0.2, 0.5, 0.6), Color(0.65, 0.22, 0.2), Color(0.4, 0.5, 0.3)][i]
		ProcMesh.box(root, Vector3(5.0, 2.45, 5.0), p + Vector3(0, 1.22, 0), paint, Vector3.ZERO, 0.8, 0.25) # contêineres empilhados
		ProcMesh.box(root, Vector3(5.0, 2.45, 5.0), p + Vector3(0, 3.76, 0), paint.lightened(0.2), Vector3.ZERO, 0.8, 0.25)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				ProcMesh.box(root, Vector3(0.3, 5.0, 0.3), p + Vector3(sx * 2.45, 2.5, sz * 2.45), Color(0.25, 0.26, 0.3), Vector3.ZERO, 0.8, 0.25)
		FendaScenery.skull(root, p + Vector3(0, 4.9, 0), -p.normalized(), 4.0)
	# lado de fora: naves, costelas e um planeta com anel
	FendaScenery.stars(root, rng, 260, 0.05)
	var rings: Array[Color] = [Color(0.55, 0.75, 0.85), Color(0.35, 0.5, 0.7)]
	FendaScenery.planet(root, Vector3(-230, 150, -400), 62.0, Color(0.5, 0.32, 0.7), rings, Vector3(24, 0, 14))
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		match i % 3:
			0:
				FendaScenery.wreck(root, out * 88.0, Vector3(-out.z, 0, out.x), 2.4, [Color(0.85, 0.5, 0.15), Color(0.25, 0.55, 0.65)][(i / 3) % 2], [NEON, Color(1.0, 0.5, 0.15)][(i / 3) % 2])
			1:
				FendaScenery.ribs(root, out * 86.0 + Vector3(-out.z, 0, out.x) * -9.0, Vector3(-out.z, 0, out.x), 8.0, 13.0, 6)
			2:
				FendaScenery.skull(root, out * 82.0, -out, 11.0)
				Nature._rock(root, out * 96.0, 9.0, Color(0.7, 0.66, 0.85), i)
