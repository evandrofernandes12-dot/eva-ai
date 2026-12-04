extends RefCounted
## Segunda habilidade de cada classe (2º botão de habilidade do CombatHUD). Chamada pelo
## CombatController.anim_trigger_skill no instante da conjuração:
## - guerreiro, Salto Esmagador: pula até o inimigo mais perto e cai com a espada abrindo uma cratera;
## - lanceiro, Chuva de Lanças: lança de luz sobe ao céu e caem lanças de raio na área, com trovões;
## - arqueiro, Chuva de Flechas: flecha para cima e chovem flechas por alguns segundos num círculo;
## - mago, Meteoro: círculo de aviso no chão e um meteoro em chamas cai deixando cratera em brasa.
## Leve para celular: malhas simples compartilhadas, sem luz dinâmica nem sombra.

# guerreiro
const SALTO_ALCANCE := 14.0      # m: inimigo mais longe que ele alcança no pulo
const SALTO_TEMPO := 0.55        # s no ar
const SALTO_ALTURA := 3.2        # m no ponto mais alto
# lanceiro
const LANCAS := 8                # lanças que caem
const LANCA_INTERVALO := 0.09    # s entre uma lança e outra
const LANCA_RAIO := 1.8          # m de dano de cada lança
const LANCA_QUEDA := 0.22        # s da lança caindo do céu
const LANCA_ESCALA := 2.2        # tamanho das lanças de luz
# arqueiro
const CHUVA_FLECHAS_S := 0.03    # s entre flechas que caem
const FLECHA_ESCALA := 2.0       # tamanho das flechas da chuva
const CHUVA_TICK := 0.4          # s entre cada dano na área
# mago
const METEORO_AVISO := 0.9       # s do círculo de aviso até o meteoro bater
const METEORO_TAMANHO := 1.3     # raio da pedra (m)

static var _malha_flecha: Mesh
static var _malha_lanca: Mesh

static func usar(cc: CombatController, s: SkillData, dano: int) -> void:
	match s.skill_type:
		SkillData.SkillType.LEAP_SLAM:
			_salto(cc, s, dano)
		SkillData.SkillType.SPEAR_RAIN:
			_chuva_lancas(cc, s, dano)
		SkillData.SkillType.ARROW_RAIN:
			_chuva_flechas(cc, s, dano)
		SkillData.SkillType.METEOR:
			_meteoro(cc, s, dano)

# ---------- ajudas ----------
static func _inimigos(cc: CombatController) -> Array:
	var l: Variant = cc.jogo.get("enemies") if cc.jogo != null else null
	return l if l is Array else []

static func _vivo(e) -> bool:
	return is_instance_valid(e) and e.get("_dead") != true

static func _mais_perto(cc: CombatController, de: Vector3, alcance: float) -> Node3D:
	var melhor: Node3D = null
	var bd := alcance
	for e in _inimigos(cc):
		if _vivo(e):
			var d: float = (e as Node3D).global_position.distance_to(de)
			if d < bd:
				bd = d
				melhor = e
	return melhor

## Inimigo mais perto (até `alcance`) ou `padrao` metros à frente do herói.
static func _ponto(cc: CombatController, alcance: float, padrao: float) -> Vector3:
	var p := cc.dono.global_position
	var e := _mais_perto(cc, p, alcance)
	if e != null:
		return Vector3(e.global_position.x, p.y, e.global_position.z)
	return p + cc._frente() * padrao

## Dano em todos os inimigos a até `r` m (no chão) de `c`. Devolve quantos acertou.
static func _ferir_area(cc: CombatController, c: Vector3, r: float, dano: int) -> int:
	var n := 0
	for e in _inimigos(cc).duplicate():
		if not _vivo(e):
			continue
		var v: Vector3 = (e as Node3D).global_position - c
		v.y = 0.0
		if v.length() <= r + 0.5:
			cc.jogo.ferir(e, dano, c, false)
			n += 1
	return n

static func _mat_luz(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	m.disable_fog = true
	return m

## Anel no chão que marca a área (aditivo, cresce e pulsa até sumir).
static func _marca(pai: Node, c: Vector3, raio: float, cor: Color, dura: float) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(raio * 2.0, raio * 2.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = _tex_anel()
	m.albedo_color = Color(cor.r, cor.g, cor.b, 0.0)
	pm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	mi.global_position = c + Vector3(0, 0.05, 0)
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 1.0, 0.2)
	tw.tween_interval(maxf(0.0, dura - 0.5))
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(mi.queue_free)
	return mi

static var _anel: Texture2D
static func _tex_anel() -> Texture2D:
	if _anel != null:
		return _anel
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 0.8, 0.9, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.18), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_anel = t
	return t

# ---------- guerreiro: Salto Esmagador ----------
static func _salto(cc: CombatController, s: SkillData, dano: int) -> void:
	var pl := cc.dono
	var de := pl.global_position
	var ate := _ponto(cc, SALTO_ALCANCE, 6.0)
	var dir := ate - de
	dir.y = 0.0
	if dir.length() > 1.4:   # cai na frente do inimigo, não em cima dele
		ate -= dir.normalized() * 1.2
		pl.rotation.y = atan2(dir.x, dir.z)
	pl.set("_busy", SALTO_TEMPO + 0.5)
	pl.set_physics_process(false)
	Vfx.poeira(cc.jogo, de, 1.5, Color(0.4, 0.34, 0.27), 14)
	Vfx.brilho(cc.jogo, de + Vector3(0, 1.0, 0), s.buff_color, 1.6, 0.25)
	Som.efeito("espada", de)
	var ap: Variant = pl.get("_ap")
	if ap is AnimationPlayer:
		Fit.play(ap, Fit.find_anim(ap, ["NinjaJump_Idle", "Jump"]), false, 1.0)
	cc.rastro_golpe()
	var tw := pl.create_tween()
	tw.tween_method(func(u: float):
		if is_instance_valid(pl):
			pl.global_position = de.lerp(ate, u) + Vector3(0, 4.0 * SALTO_ALTURA * u * (1.0 - u), 0), 0.0, 1.0, SALTO_TEMPO)
	tw.tween_callback(func():
		if not is_instance_valid(pl):
			return
		pl.set_physics_process(true)
		if ap is AnimationPlayer:
			Fit.play(ap, Fit.find_anim(ap, ["Sword_Regular_C", "Sword_Attack"]), false, 1.6)
		_cratera(cc, s, dano, ate + cc._frente() * 0.9))

static func _cratera(cc: CombatController, s: SkillData, dano: int, c: Vector3) -> void:
	var z := cc._zona(s, dano, c, "onda")   # fissuras em brasa, pontas de pedra, pedras voando e arremesso
	z.tremor = s.camera_trauma
	var pai := cc.jogo
	Vfx.brilho(pai, c + Vector3(0, 0.8, 0), s.buff_color, s.area_radius * 0.7, 0.35)
	Vfx.explosao_fogo(pai, c, 1.6)
	_marca(pai, c, s.area_radius * 1.2, s.buff_color, 0.6)
	Som.efeito("pedra", c)
	Som.efeito("trovao", c, -4.0)

# ---------- lanceiro: Chuva de Lanças ----------
static func _chuva_lancas(cc: CombatController, s: SkillData, dano: int) -> void:
	var pai := cc.jogo
	var mao := cc.dono.global_position + Vector3(0, 2.0, 0)
	var c := _ponto(cc, 18.0, 8.0)
	# lança de luz subindo ao céu
	var sobe := _lanca(s.buff_color)
	pai.add_child(sobe)
	sobe.global_position = mao
	sobe.rotation.x = PI   # ponta para cima
	var tw := sobe.create_tween()
	tw.tween_property(sobe, "global_position", mao + Vector3(0, 16, 0), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(sobe.queue_free)
	Vfx.brilho(pai, mao, s.buff_color, 1.2, 0.2)
	Som.efeito("magia", mao)
	_marca(pai, c, s.area_radius, s.buff_color, 0.5 + LANCAS * LANCA_INTERVALO + 0.6)
	# pontos: primeiro em cima dos inimigos da área, o resto espalhado
	var pontos: Array = []
	for e in _inimigos(cc):
		if _vivo(e) and (e as Node3D).global_position.distance_to(c) < s.area_radius + 1.0 and pontos.size() < LANCAS:
			pontos.append((e as Node3D).global_position)
	var rng := RandomNumberGenerator.new()
	while pontos.size() < LANCAS:
		var a := rng.randf() * TAU
		pontos.append(c + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * s.area_radius)
	var arv := cc.dono.get_tree()
	for i in pontos.size():
		var p: Vector3 = pontos[i]
		arv.create_timer(0.45 + i * LANCA_INTERVALO).timeout.connect(_cair_lanca.bind(cc, s, dano, p))

static func _lanca(cor: Color) -> Node3D:
	if _malha_lanca == null:
		var st := SurfaceTool.new()
		var haste := CylinderMesh.new()
		haste.top_radius = 0.06
		haste.bottom_radius = 0.06
		haste.height = 2.6
		haste.radial_segments = 6
		haste.rings = 1
		st.append_from(haste, 0, Transform3D(Basis(), Vector3(0, 1.3, 0)))
		var ponta := CylinderMesh.new()
		ponta.top_radius = 0.0
		ponta.bottom_radius = 0.16
		ponta.height = 0.6
		ponta.radial_segments = 6
		ponta.rings = 1
		st.append_from(ponta, 0, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.3, 0)))   # ponta para baixo
		_malha_lanca = st.commit()
	var r := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_lanca
	mi.material_override = _mat_luz(Color(0.85, 0.95, 1.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	var halo := Vfx.bola_luz(1.4, Color(cor.r, cor.g, cor.b, 0.9))
	halo.position = Vector3(0, 0.6, 0)
	halo.scale = Vector3(0.5, 2.2, 0.5)
	r.add_child(halo)
	return r

static func _cair_lanca(cc: CombatController, s: SkillData, dano: int, p: Vector3) -> void:
	if not is_instance_valid(cc) or cc.jogo == null:
		return
	var pai := cc.jogo
	var l := _lanca(Color(0.55, 0.8, 1.0))
	pai.add_child(l)
	var topo := p + Vector3(1.2, 18.0, 0.8)
	l.global_position = topo
	l.global_basis = Basis(Quaternion(Vector3.DOWN, (p - topo).normalized())).scaled(Vector3.ONE * LANCA_ESCALA)   # a ponta (-Y) aponta para onde cai
	var tw := l.create_tween()
	tw.tween_property(l, "global_position", p, LANCA_QUEDA).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Vfx.brilho(pai, p + Vector3(0, 0.8, 0), Color(0.6, 0.85, 1.0), LANCA_RAIO * 1.6, 0.3)
		Vfx.faiscas(pai, p + Vector3(0, 0.3, 0), Color(0.6, 0.85, 1.0), 40, 2.4)
		Vfx.rachaduras(pai, p, LANCA_RAIO, 1.6)
		Vfx.detritos(pai, p, 0.8, 10)
		Vfx.poeira(pai, p, 1.0, Color(0.4, 0.36, 0.32), 8)
		_raio_ceu(pai, p)
		CameraShake3D.shake(pai.get_tree(), 0.3, p, 40.0)
		Som.efeito("trovao", p, -8.0)
		_ferir_area(cc, p, LANCA_RAIO, dano))
	tw.tween_interval(0.5)   # fica cravada um instante
	tw.tween_property(l, "scale", Vector3(0.01, 1.0, 0.01), 0.2)
	tw.tween_callback(l.queue_free)

## Clarão de raio: coluna de luz do céu até o chão por um instante.
static func _raio_ceu(pai: Node, p: Vector3) -> void:
	var col := Vfx.bola_luz(1.0, Color(0.65, 0.85, 1.0, 1.0))
	pai.add_child(col)
	col.global_position = p + Vector3(0, 9.0, 0)
	col.scale = Vector3(1.2, 20.0, 1.2)
	var tw := col.create_tween()
	tw.tween_property(col, "scale", Vector3(0.05, 20.0, 0.05), 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(col.queue_free)

# ---------- arqueiro: Chuva de Flechas ----------
static func _chuva_flechas(cc: CombatController, s: SkillData, dano: int) -> void:
	var pai := cc.jogo
	var c := _ponto(cc, 25.0, 10.0)
	var de := cc.dono.global_position + Vector3(0, 1.5, 0)
	var pd: Variant = cc.ponto_disparo()
	if pd != null:
		de = pd
	# flecha brilhante sai do arco na direção da mira (para o céu, MIRA_CHUVA graus)
	var ang := deg_to_rad(CombatController.MIRA_CHUVA)
	var dir := (cc._frente() * cos(ang) + Vector3.UP * sin(ang)).normalized()
	var sobe := _flecha(s.buff_color)
	pai.add_child(sobe)
	sobe.global_position = de
	sobe.global_basis = Basis(Quaternion(Vector3.DOWN, dir)).scaled(Vector3.ONE * FLECHA_ESCALA)   # ponta (-Y) para onde voa
	var tw := sobe.create_tween()
	tw.tween_property(sobe, "global_position", de + dir * 22.0, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(sobe.queue_free)
	Vfx.brilho(pai, de, s.buff_color, 0.9, 0.2)
	Vfx.faiscas(pai, de, s.buff_color, 14, 1.0)
	Som.efeito("flecha", de)
	_marca(pai, c, s.area_radius, s.buff_color, 0.3 + s.duration + 0.3)
	# chuva: um nó que vive `duration` segundos e solta flechas
	var chuva := Node3D.new()
	pai.add_child(chuva)
	chuva.global_position = c
	var rng := RandomNumberGenerator.new()
	var arv := pai.get_tree()
	var n := int(s.duration / CHUVA_FLECHAS_S)
	for i in n:
		arv.create_timer(0.3 + i * CHUVA_FLECHAS_S).timeout.connect(func():
			if not is_instance_valid(chuva):
				return
			var a := rng.randf() * TAU
			var p := c + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * s.area_radius
			_cair_flecha(pai, p, s.buff_color, i % 4 == 0))
	var ticks := int(s.duration / CHUVA_TICK)
	for k in ticks:
		arv.create_timer(0.5 + k * CHUVA_TICK).timeout.connect(func():
			if is_instance_valid(cc):
				_ferir_area(cc, c, s.area_radius, dano))
	arv.create_timer(0.6 + s.duration).timeout.connect(chuva.queue_free)

static func _flecha(cor: Color) -> Node3D:
	if _malha_flecha == null:
		var st := SurfaceTool.new()
		var haste := BoxMesh.new()
		haste.size = Vector3(0.035, 0.9, 0.035)
		st.append_from(haste, 0, Transform3D(Basis(), Vector3(0, 0.45, 0)))
		var ponta := CylinderMesh.new()
		ponta.top_radius = 0.0
		ponta.bottom_radius = 0.06
		ponta.height = 0.18
		ponta.radial_segments = 4
		ponta.rings = 1
		st.append_from(ponta, 0, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.09, 0)))
		_malha_flecha = st.commit()
	var r := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_flecha
	mi.material_override = _mat_luz(Color(1.0, 0.95, 0.75))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	var rastro := Vfx.bola_luz(0.7, Color(cor.r, cor.g, cor.b, 1.0))
	rastro.position = Vector3(0, 1.0, 0)
	rastro.scale = Vector3(0.4, 4.0, 0.4)
	r.add_child(rastro)
	return r

static func _cair_flecha(pai: Node, p: Vector3, cor: Color, com_efeito: bool) -> void:
	var f := _flecha(cor)
	pai.add_child(f)
	var topo := p + Vector3(-1.5, 12.0, -1.0)
	f.global_position = topo
	var dir := (p - topo).normalized()
	f.global_basis = Basis(Quaternion(Vector3.DOWN, dir)).scaled(Vector3.ONE * FLECHA_ESCALA)   # a ponta (-Y) aponta para onde cai
	var tw := f.create_tween()
	tw.tween_property(f, "global_position", p + dir * 0.25, 0.22).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if f.get_child_count() > 1:
			f.get_child(1).visible = false   # cravada: some o rastro
		if com_efeito:
			Vfx.faiscas(pai, p + Vector3(0, 0.1, 0), cor, 8, 0.8)
			Vfx.poeira(pai, p, 0.5, Color(0.4, 0.34, 0.27), 4))
	tw.tween_interval(0.7)
	tw.tween_callback(f.queue_free)

# ---------- mago: Meteoro ----------
static func _meteoro(cc: CombatController, s: SkillData, dano: int) -> void:
	var pai := cc.jogo
	var c := _ponto(cc, 16.0, 8.0)
	_marca(pai, c, s.area_radius, Color(1.0, 0.3, 0.05), METEORO_AVISO + 0.3)
	Vfx.brilho(pai, cc.dono.global_position + Vector3(0, 2.2, 0), s.buff_color, 1.4, 0.3)
	Som.efeito("magia", cc.dono.global_position)
	var pedra := Node3D.new()
	var sp := SphereMesh.new()
	sp.radius = METEORO_TAMANHO
	sp.height = METEORO_TAMANHO * 1.8
	sp.radial_segments = 9
	sp.rings = 5
	var mr := StandardMaterial3D.new()
	mr.albedo_color = Color(0.18, 0.12, 0.1)
	mr.roughness = 1.0
	mr.emission_enabled = true
	mr.emission = Color(1.0, 0.35, 0.05)
	mr.emission_energy_multiplier = 0.45   # brasa por dentro, mas a pedra continua escura
	sp.material = mr
	var mi := MeshInstance3D.new()
	mi.mesh = sp
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pedra.add_child(mi)
	var ch := Vfx.chamas(Vector3.ONE * METEORO_TAMANHO * 0.8, 1.1, 180, Color(1.0, 0.45, 0.1))
	pedra.add_child(ch)
	pai.add_child(pedra)
	var topo := c + Vector3(-9.0, 26.0, -7.0)
	pedra.global_position = topo
	var tw := pedra.create_tween()
	tw.tween_property(pedra, "global_position", c + Vector3(0, METEORO_TAMANHO * 0.4, 0), METEORO_AVISO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mi, "rotation", Vector3(4.0, 2.0, 1.0), METEORO_AVISO)
	tw.tween_callback(func():
		pedra.queue_free()
		if is_instance_valid(cc):
			_impacto_meteoro(cc, s, dano, c))

static func _impacto_meteoro(cc: CombatController, s: SkillData, dano: int, c: Vector3) -> void:
	var pai := cc.jogo
	var r := s.area_radius
	Vfx.explosao_fogo(pai, c, r * 0.6)
	Vfx.explosao_fogo(pai, c + Vector3(0, 1.0, 0), r * 0.35)
	Vfx.brilho(pai, c + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.15), r * 1.1, 0.45)
	Vfx.rachaduras(pai, c, r * 0.9, 3.0)
	Vfx.espinhos(pai, c, r * 0.8, Color(0.3, 0.2, 0.16))
	Vfx.detritos(pai, c, r * 0.8, 44)
	Vfx.poeira(pai, c, r, Color(0.3, 0.25, 0.22), 36)
	Vfx.faiscas(pai, c + Vector3(0, 0.5, 0), Color(1.0, 0.6, 0.2), 60, 3.0)
	var fogo := Vfx.chamas(Vector3(r * 0.45, 0.1, r * 0.45), 0.5, 90, Color(1.0, 0.45, 0.1))   # cratera queimando
	pai.add_child(fogo)
	fogo.global_position = c
	pai.get_tree().create_timer(2.5).timeout.connect(fogo.queue_free)
	CameraShake3D.shake(pai.get_tree(), s.camera_trauma, c, 60.0)
	Som.efeito("fogo", c)
	Som.efeito("trovao", c)
	Som.efeito("pedra", c)
	_ferir_area(cc, c, r, dano)
