extends RefCounted
class_name Vfx
## Peças de efeito visual compartilhadas (leves para celular: sem luz dinâmica, sem sombra, texturas geradas
## por código e reaproveitadas). Toda partícula usa a textura redonda suave: nada de quadrados.

static var _tex_suave: GradientTexture2D
static var _tex_nucleo: GradientTexture2D
static var _mats := {}
static var _tex_rachas: ImageTexture
static var _tex_brasa: ImageTexture

## Bolinha suave (centro forte, borda some): base de faíscas, chamas, poeira e brilhos.
static func tex_suave() -> Texture2D:
	if _tex_suave == null:
		_tex_suave = _radial(PackedFloat32Array([0.0, 0.18, 0.55, 1.0]), PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)]))
	return _tex_suave

## Ponto de luz pequeno e duro no meio (faíscas e brasas: parecem quentes, não "bolhas").
static func tex_nucleo() -> Texture2D:
	if _tex_nucleo == null:
		_tex_nucleo = _radial(PackedFloat32Array([0.0, 0.12, 0.35, 1.0]), PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)]))
	return _tex_nucleo

static func _radial(offs: PackedFloat32Array, cores: PackedColorArray) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = offs
	g.colors = cores
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

## Material de partícula (billboard que respeita escala/rotação da partícula). aditivo = brilho; senão fumaça/poeira.
static func mat_particula(aditivo := true, nucleo := false) -> StandardMaterial3D:
	var chave := "%s%s" % [aditivo, nucleo]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if aditivo else BaseMaterial3D.BLEND_MODE_MIX
	m.disable_fog = aditivo   # aditivo: a neblina somada deixava o brilho leitoso de dia
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = tex_nucleo() if nucleo else tex_suave()
	_mats[chave] = m
	return m

static func quad(tamanho: float, aditivo := true, nucleo := false) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(tamanho, tamanho)
	q.material = mat_particula(aditivo, nucleo)
	return q

## Bola de luz fixa (billboard) para colocar numa MeshInstance3D: ponta da flecha de fogo, núcleo de magia.
static func bola_luz(tamanho: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tamanho, tamanho)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true   # aditivo: a neblina somada deixava o brilho leitoso de dia
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = tex_suave()
	m.albedo_color = cor
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Explosão de fogo (flecha de fogo, bola de fogo): bolas de chama abrindo + faíscas.
static func explosao_fogo(pai: Node, pos: Vector3, raio: float) -> void:
	var p := _base(26, 0.55, quad(0.9))
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, 2.0, 0)
	p.initial_velocity_min = raio * 1.2
	p.initial_velocity_max = raio * 2.4
	p.damping_min = raio * 3.0
	p.damping_max = raio * 4.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.scale_amount_curve = curva([0.0, 0.4, 0.25, 1.0, 1.0, 0.2])
	p.color_ramp = rampa([Color(1, 0.95, 0.8, 1), Color(1, 0.6, 0.15, 0.9), Color(0.7, 0.15, 0.03, 0.5), Color(0.15, 0.08, 0.05, 0.0)], [0.0, 0.25, 0.6, 1.0])
	_soltar(pai, p, pos, 0.7)
	faiscas(pai, pos, Color(1.0, 0.55, 0.15), 22, 1.3)

## Rachaduras no chão (gerada uma vez): fendas em zigue-zague saindo do centro, com galhos e ponta fina.
static func tex_rachaduras(brasa := false) -> Texture2D:
	if _tex_rachas == null:
		_tex_rachas = _gerar_rachas(1.0)
		_tex_brasa = _gerar_rachas(0.38)   # mesmas fendas (mesma semente), só o miolo: a brasa fica DENTRO da fenda escura
	return _tex_brasa if brasa else _tex_rachas

static func _gerar_rachas(grossura: float) -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var c := Vector2(n, n) * 0.5
	var fendas := 13
	for i in fendas:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(fendas)
		_fenda(img, rng, c + Vector2(cos(a), sin(a)) * 10.0, a, rng.randf_range(70.0, 122.0), 2.4 * grossura, true)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _fenda(img: Image, rng: RandomNumberGenerator, de: Vector2, ang: float, comp: float, grossura: float, galhos: bool) -> void:
	var p := de
	var andou := 0.0
	while andou < comp:
		ang += rng.randf_range(-0.45, 0.45)
		var passo := rng.randf_range(4.0, 8.0)
		var q := p + Vector2(cos(ang), sin(ang)) * passo
		var g := maxf(0.35, grossura * (1.0 - andou / comp))
		for k in 4:   # traço entre p e q
			_ponto(img, p.lerp(q, k / 4.0), g)
		if galhos and rng.randf() < 0.12 and andou > 15.0:
			_fenda(img, rng, q, ang + rng.randf_range(0.5, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0), (comp - andou) * 0.45, g * 0.7, false)
		p = q
		andou += passo

static func _ponto(img: Image, c: Vector2, r: float) -> void:
	var w := img.get_width()
	for y in range(int(c.y - r - 1.0), int(c.y + r + 2.0)):
		for x in range(int(c.x - r - 1.0), int(c.x + r + 2.0)):
			if x < 0 or y < 0 or x >= w or y >= w:
				continue
			var d := Vector2(x, y).distance_to(c)
			var a := clampf(r + 0.5 - d, 0.0, 1.0)
			if a > img.get_pixel(x, y).a:
				img.set_pixel(x, y, Color(1, 1, 1, a))

## Rachaduras escuras com brasa por dentro que esfria e some (chão do terremoto).
static func rachaduras(pai: Node, pos: Vector3, raio: float, dura := 2.2) -> void:
	var raiz := Node3D.new()
	pai.add_child(raiz)
	raiz.global_position = pos + Vector3(0, 0.02, 0)
	raiz.rotation.y = randf() * TAU
	var mats: Array = []
	for camada in 3:   # 0 = mancha escura, 1 = fendas escuras, 2 = brasa nas fendas
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.render_priority = camada
		var lado := raio * 2.2
		match camada:
			0:
				m.albedo_texture = tex_suave()
				m.albedo_color = Color(0.12, 0.09, 0.06, 0.55)
				lado = raio * 1.5
			1:
				m.albedo_texture = tex_rachaduras()
				m.albedo_color = Color(0.05, 0.035, 0.025, 1.0)
			2:
				m.albedo_texture = tex_rachaduras(true)
				m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				m.disable_fog = true   # aditivo: a neblina somada deixava o brilho leitoso de dia
				m.albedo_color = Color(1.0, 0.38, 0.06, 1.0)
		var pm := PlaneMesh.new()
		pm.size = Vector2(lado, lado)
		pm.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = 0.005 * camada
		raiz.add_child(mi)
		mats.append(m)
	raiz.scale = Vector3(0.3, 1, 0.3)
	var tw := raiz.create_tween()
	tw.tween_property(raiz, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mats[2], "albedo_color:a", 0.0, dura * 0.55).set_delay(0.25)
	tw.tween_interval(maxf(0.0, dura - 0.8))
	tw.tween_property(mats[1], "albedo_color:a", 0.0, 0.6)
	tw.parallel().tween_property(mats[0], "albedo_color:a", 0.0, 0.6)
	tw.tween_callback(raiz.queue_free)

## Curva de 0..1 por pontos [x, y, x, y...].
static func curva(p: Array) -> Curve:
	var c := Curve.new()
	for i in range(0, p.size(), 2):
		c.add_point(Vector2(p[i], p[i + 1]))
	return c

static func rampa(cores: Array, offs: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cores)
	return g

static func _base(qtd: int, vida: float, malha: Mesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.mesh = malha
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## Chamas contínuas numa caixa (arco em chamas, flecha de fogo). Partículas no mundo: a chama "fica para trás".
static func chamas(extents: Vector3, tamanho := 0.2, qtd := 32, cor := Color(1.0, 0.45, 0.1)) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Chamas"
	var f := _base(qtd, 0.42, quad(tamanho))
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = extents
	f.direction = Vector3.UP
	f.spread = 15.0
	f.gravity = Vector3(0, 3.2, 0)
	f.initial_velocity_min = 0.2
	f.initial_velocity_max = 0.6
	f.angle_min = -180.0
	f.angle_max = 180.0
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.3
	f.scale_amount_curve = curva([0.0, 0.35, 0.18, 1.0, 1.0, 0.0])
	f.color_ramp = rampa([Color(1.0, 0.95, 0.75, 0.9), Color(1.0, 0.72, 0.22, 0.85), Color(cor.r, cor.g * 0.8, cor.b * 0.5, 0.6), Color(0.45, 0.08, 0.02, 0.0)], [0.0, 0.2, 0.55, 1.0])
	raiz.add_child(f)
	var b := _base(maxi(4, qtd / 4), 0.8, quad(tamanho * 0.22, true, true))   # brasas soltas subindo
	b.local_coords = false
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b.emission_box_extents = extents
	b.direction = Vector3.UP
	b.spread = 40.0
	b.gravity = Vector3(0, 1.5, 0)
	b.initial_velocity_min = 0.6
	b.initial_velocity_max = 1.6
	b.color_ramp = rampa([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.4, 0.05, 0.0)], [0.0, 1.0])
	raiz.add_child(b)
	return raiz

## Explosão rápida de faíscas (impacto de golpe, ponta da flecha). Some sozinha.
static func faiscas(pai: Node, pos: Vector3, cor: Color, qtd := 16, forca := 1.0) -> void:
	var p := _base(qtd, 0.45, quad(0.07 * forca, true, true))
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -9.0, 0)
	p.initial_velocity_min = 3.0 * forca
	p.initial_velocity_max = 7.0 * forca
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_curve = curva([0.0, 1.0, 1.0, 0.0])
	p.color_ramp = rampa([Color(1, 1, 0.9, 1), cor, Color(cor, 0.0)], [0.0, 0.35, 1.0])
	_soltar(pai, p, pos, 0.6)

## Brilho redondo que abre e some (substitui a esfera sólida dos clarões).
static func brilho(pai: Node, pos: Vector3, cor: Color, raio: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true   # aditivo: a neblina somada deixava o brilho leitoso de dia
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.no_depth_test = false
	m.albedo_texture = tex_suave()
	m.albedo_color = Color(cor.r, cor.g, cor.b, 1.0)
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * raio * 0.6
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * raio * 2.6, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

## Pedras voando do chão (terremoto). Malha facetada iluminada, gira e cai com gravidade forte.
static func detritos(pai: Node, pos: Vector3, raio: float, qtd := 36) -> void:
	var pedra := SphereMesh.new()
	pedra.radius = 0.5
	pedra.height = 0.8
	pedra.radial_segments = 5
	pedra.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.25, 0.2)
	m.roughness = 1.0
	pedra.material = m
	var p := _base(qtd, 1.5, pedra)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.1
	p.emission_ring_radius = raio * 0.75
	p.emission_ring_inner_radius = 0.4
	p.direction = Vector3.UP
	p.spread = 28.0
	p.gravity = Vector3(0, -22.0, 0)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 12.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.18
	p.scale_amount_max = 0.55
	p.scale_amount_curve = curva([0.0, 1.0, 0.8, 1.0, 1.0, 0.0])
	_soltar(pai, p, pos + Vector3(0, 0.1, 0), 1.7)

## Nuvem de poeira que corre para fora pelo chão (terremoto, impacto pesado).
static func poeira(pai: Node, pos: Vector3, raio: float, cor := Color(0.36, 0.3, 0.24), qtd := 36) -> void:
	var p := _base(qtd, 1.6, quad(1.6, false))
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.05
	p.emission_ring_radius = 1.0
	p.emission_ring_inner_radius = 0.6
	p.direction = Vector3(1, 0.12, 0)
	p.spread = 180.0
	p.flatness = 0.85
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = raio * 1.3
	p.initial_velocity_max = raio * 2.0
	p.damping_min = raio * 1.1
	p.damping_max = raio * 1.6
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.5
	p.scale_amount_curve = curva([0.0, 0.5, 0.3, 1.2, 1.0, 2.2])
	p.color_ramp = rampa([Color(cor, 0.0), Color(cor, 0.55), Color(cor, 0.3), Color(cor, 0.0)], [0.0, 0.08, 0.5, 1.0])
	_soltar(pai, p, pos + Vector3(0, 0.35, 0), 1.7)

## Pontas de pedra que rompem o chão em dois anéis e afundam de novo (um MultiMesh = uma chamada de desenho).
static func espinhos(pai: Node, pos: Vector3, raio: float, cor := Color(0.46, 0.39, 0.32)) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.42
	cone.height = 1.8
	cone.radial_segments = 4
	cone.rings = 1
	cone.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.albedo_color = cor.darkened(0.1)
	m.roughness = 1.0
	cone.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	var aneis := [[raio * 0.42, 9], [raio * 0.78, 14]]
	var total := 0
	for a: Array in aneis:
		total += int(a[1])
	mm.instance_count = total
	var k := 0
	for a: Array in aneis:
		var r: float = a[0]
		var n: int = a[1]
		for i in n:
			var ang := TAU * (float(i) + randf_range(-0.3, 0.3)) / float(n)
			var d := r + randf_range(-0.5, 0.5)
			var lugar := Vector3(cos(ang) * d, 0.0, sin(ang) * d)
			var fora := lugar.normalized()
			var b := Basis(fora.cross(Vector3.UP).normalized(), randf_range(0.25, 0.55))   # tombadas para fora
			b = b * Basis(Vector3.UP, randf() * TAU)
			var e := randf_range(0.65, 1.3)
			b = b * Basis.from_scale(Vector3(e * randf_range(0.7, 1.2), e * randf_range(0.8, 1.6), e * randf_range(0.7, 1.2)))
			mm.set_instance_transform(k, Transform3D(b, lugar + Vector3(0, 0.6, 0)))
			k += 1
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	pai.add_child(mi)
	mi.global_position = pos + Vector3(0, -2.2, 0)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position:y", pos.y - 0.3, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(mi, "global_position:y", pos.y - 2.4, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)

## Brilho subindo em volta (zona mágica): orbes suaves em espiral.
static func orbes(extents_raio: float, cor: Color, qtd := 24) -> CPUParticles3D:
	var p := _base(qtd, 1.6, quad(0.16))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.05
	p.emission_ring_radius = extents_raio
	p.emission_ring_inner_radius = extents_raio * 0.2
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.4
	p.tangential_accel_min = 1.5
	p.tangential_accel_max = 3.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.scale_amount_curve = curva([0.0, 0.0, 0.2, 1.0, 1.0, 0.0])
	p.color_ramp = rampa([Color(1, 1, 1, 0.0), cor.lerp(Color.WHITE, 0.4), Color(cor, 0.0)], [0.0, 0.2, 1.0])
	return p

static func _soltar(pai: Node, p: CPUParticles3D, pos: Vector3, vida: float) -> void:
	pai.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(vida).timeout.connect(p.queue_free)
