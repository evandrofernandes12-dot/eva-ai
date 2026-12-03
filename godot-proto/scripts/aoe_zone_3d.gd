extends Area3D
class_name AoEZone3D
## Ataque em área: acerta as Hurtbox3D no alcance (ignora o conjurador e quem não é alvo).
## - "onda" (Terremoto do lanceiro): impacto único enorme — onda de choque com fissuras em brasa, pontas de pedra
##   rompendo o chão, pedras voando, nuvem de poeira, inimigos arremessados para cima e tremor forte;
## - "corte" (Onda de Espada do guerreiro): meia-lua de energia que corre para a frente e corta quem estiver
##   no caminho;
## - "circulo" (Conjuração do mago): zona persistente com dano a cada tick (colunas de energia).
## Leve para celular: sem luz dinâmica nem sombra; partículas com textura suave compartilhada (Vfx).

var conjurador: Node3D
var alvos: Array = []            # se não vazio, só fere estes (os inimigos)
var dano := 10
var raio := 4.0                  # "corte": meia largura do caminho
var duracao := 0.0
var tick := 0.5
var cor := Color(1, 1, 1)
var estilo := "anel"
var tremor := 0.0                # trauma da câmera no impacto (zona persistente: no começo e um pouco a cada tick)
var raio_tremor := 40.0
var alcance := 9.0               # "corte": distância que a meia-lua percorre
var visual: Node3D               # spawn_scene da habilidade (se vier); senão o jogo cria por código

var _tremeu := false
var _t := 0.0
var _prox_tick := 0.0
var _feito := false
var _ja: Array = []
var _lua: Node3D                 # meia-lua do corte
var _lua2: Node3D                # segunda meia-lua, cruzada (X)
var _rasgo := 0.0                # "corte": até onde o chão já foi rasgado (m)
var _fim_corte := false

const SHADER_RUNAS := preload("res://shaders/mage_rune_circle.gdshader")
const SHADER_TERREMOTO := preload("res://shaders/earthquake_ring.gdshader")
const SHADER_PILAR := preload("res://shaders/energy_pillar.gdshader")
const FADE := 0.4                # s do fade-in/fade-out do círculo do mago
const ONDA_DUR := 0.55           # s da onda do terremoto (progress 0 -> 1)
const RACHAS_FICAM := 2.2        # s que as fissuras em brasa ficam no chão
const ARREMESSO := 1.8           # m que o terremoto joga os inimigos para cima
const CORTE_DUR := 0.42          # s da meia-lua do guerreiro até o fim do alcance
const RASGO_PASSO := 1.6         # m entre cada pedaço de chão rasgado pela meia-lua
const LUA_ESCALA := Vector2(0.8, 1.5)   # tamanho da meia-lua no começo e no fim do caminho
const COLUNAS_SORTEADAS := 2     # mago: colunas em lugares aleatórios a cada tick (além das sob os atingidos)
const COLUNAS_MAX := 6           # limite por tick (celular)
var _shader: ShaderMaterial

func _ready() -> void:
	collision_layer = 0
	collision_mask = Hurtbox3D.CAMADA
	monitorable = false
	monitoring = true
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = (alcance + raio) if estilo == "corte" else raio
	cil.height = 4.0
	cs.shape = cil
	cs.position.y = 1.5
	add_child(cs)
	if visual != null:
		add_child(visual)
	else:
		_visual()

func _visual() -> void:
	match estilo:
		"circulo":   # Mago: círculo de runas + feixe do céu na conjuração + orbes subindo em espiral
			var sombra := _mancha(Color(cor.r * 0.1, cor.g * 0.05, cor.b * 0.18, 0.85), raio * 2.6)   # chão escurece: a cor das runas aparece de dia
			var tws := create_tween()
			tws.tween_property(sombra, "albedo_color:a", 0.85, FADE).from(0.0)
			tws.tween_interval(maxf(0.0, duracao - FADE * 2.0))
			tws.tween_property(sombra, "albedo_color:a", 0.0, FADE)
			_plano(SHADER_RUNAS, raio * 2.0)
			_shader.set_shader_parameter("rune_color", cor)
			_shader.set_shader_parameter("emission_strength", 1.25)
			_shader.set_shader_parameter("fade_alpha", 0.0)
			var tw := create_tween()
			tw.tween_property(_shader, "shader_parameter/fade_alpha", 1.0, FADE)
			tw.tween_interval(maxf(0.0, duracao - FADE * 2.0))
			tw.tween_property(_shader, "shader_parameter/fade_alpha", 0.0, FADE)
			var o := Vfx.orbes(raio * 0.9, cor, 30)
			o.position.y = 0.1
			add_child(o)
			_feixe_ceu()
			Vfx.brilho(self, global_position + Vector3(0, 0.4, 0), cor, raio * 0.7, 0.5)
		"onda":   # Lanceiro: impacto pesado
			_plano(SHADER_TERREMOTO, raio * 2.3)
			_shader.set_shader_parameter("shock_color", cor)
			_shader.set_shader_parameter("progress", 0.0)
			_shader.set_shader_parameter("crack_fade", 0.0)   # as fissuras agora são a textura de rachaduras
			_shader.set_shader_parameter("emission_strength", 2.0)
			create_tween().tween_property(_shader, "shader_parameter/progress", 1.0, ONDA_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			var pai := get_parent()
			var c := global_position
			Vfx.rachaduras(pai, c, raio, RACHAS_FICAM)
			Vfx.espinhos(pai, c, raio)
			Vfx.detritos(pai, c, raio, 40)
			Vfx.poeira(pai, c, raio)
			Vfx.brilho(pai, c + Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.4), raio * 0.55, 0.3)
			Vfx.faiscas(pai, c + Vector3(0, 0.3, 0), Color(1.0, 0.6, 0.2), 30, 1.6)
		"corte":   # Guerreiro: duas meias-luas cruzadas (X) correndo para a frente, rasgando o chão
			var pai := get_parent()
			var c := global_position
			Vfx.brilho(pai, c + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.3), 2.0, 0.3)   # explosão de poder no herói
			Vfx.faiscas(pai, c + Vector3(0, 0.8, 0), cor, 40, 2.0)
			Vfx.poeira(pai, c, 2.2, Color(0.4, 0.34, 0.27), 24)
			Vfx.rachaduras(pai, c, 1.8, 1.6)
			_lua = _meia_lua(-35.0)
			_lua2 = _meia_lua(35.0)
			_lua2.scale = Vector3.ONE * LUA_ESCALA.x * 0.85
			_sulco()

## Meia-lua do guerreiro (três arcos: cor, núcleo branco, borda escura) inclinada `inclina` graus, com rastro.
func _meia_lua(inclina: float) -> Node3D:
	var lua := Node3D.new()
	lua.name = "MeiaLua"
	lua.position = Vector3(0, 0.9, 0)
	lua.rotation.z = deg_to_rad(inclina)   # diagonal, como o corte da espada
	add_child(lua)
	lua.add_child(_arco(raio * 1.14, raio * 0.6, Color(0.75, 0.25, 0.02, 0.9), false))   # contorno (aparece de dia)
	lua.add_child(_arco(raio * 1.1, raio * 0.75, Color(cor.r, cor.g * 0.7, cor.b * 0.25, 1.0)))
	lua.add_child(_arco(raio * 1.02, raio * 0.18, Color(0.75, 0.7, 0.6, 1)))
	lua.add_child(_arco(raio * 0.86, raio * 0.4, Color(cor.r * 0.8, cor.g * 0.4, cor.b * 0.1, 1.0)))
	var rastro := Vfx.orbes(0.05, cor, 50)   # faíscas que ficam para trás da meia-lua
	rastro.local_coords = false
	rastro.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rastro.emission_box_extents = Vector3(raio * 0.9, 0.15, 0.2)
	rastro.position = Vector3(0, 0, -raio * 0.8)
	rastro.lifetime = 0.5
	rastro.initial_velocity_min = 0.3
	rastro.initial_velocity_max = 1.0
	rastro.tangential_accel_min = 0.0
	rastro.tangential_accel_max = 0.0
	lua.add_child(rastro)
	lua.scale = Vector3.ONE * LUA_ESCALA.x
	return lua

## Sulco brilhante no chão por onde a meia-lua passa (some em 0,7 s).
func _sulco() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true   # aditivo: a neblina somada deixava o brilho leitoso de dia
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = Vfx.tex_suave()
	m.albedo_color = Color(cor.r, cor.g * 0.8, cor.b * 0.5, 0.9)
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.0, 1.0)
	pm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0.04, -0.5)
	mi.scale = Vector3(0.6, 1, 1.0)
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale:z", alcance, CORTE_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, "position:z", -alcance * 0.5, CORTE_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)

## Mancha redonda suave no chão (mistura normal): escurece ou tinge por baixo de um efeito aditivo.
func _mancha(c: Color, lado: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = Vfx.tex_suave()
	m.albedo_color = c
	m.render_priority = -1
	var pm := PlaneMesh.new()
	pm.size = Vector2(lado, lado)
	pm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.02
	add_child(mi)
	return m

## Meia-lua em pé (plano XY, curvada para -Z) com borda externa forte e interna sumindo. Uma malha, aditiva.
func _arco(r: float, largura: float, c: Color, aditivo := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var abertura := deg_to_rad(80.0)
	var n := 24
	for i in n + 1:
		var u := float(i) / float(n)
		var a := lerpf(-abertura, abertura, u)
		var w := largura * pow(sin(u * PI), 0.8)
		var dir := Vector3(sin(a), cos(a) * 0.85, -cos(a) * 0.45)   # em pé (de frente para quem está atrás), bojo para a frente
		var forca := pow(sin(u * PI), 0.5)
		if aditivo:
			st.set_color(Color(c.r * forca, c.g * forca, c.b * forca, forca))
		else:
			st.set_color(Color(c.r, c.g, c.b, c.a * forca))
		st.add_vertex(dir * r)
		st.set_color(Color(c.r, c.g, c.b, 0) if not aditivo else Color(0, 0, 0, 0))
		st.add_vertex(dir * (r - w))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if aditivo else BaseMaterial3D.BLEND_MODE_MIX
	m.disable_fog = aditivo   # aditivo: a neblina somada deixava o brilho leitoso de dia
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Mago: feixe de luz que desce do céu no centro do círculo na hora da conjuração.
func _feixe_ceu() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_PILAR
	sm.set_shader_parameter("pillar_color", cor)
	sm.set_shader_parameter("emission_strength", 3.0)
	sm.set_shader_parameter("beam_count", 12.0)
	sm.set_shader_parameter("rise_speed", -3.0)
	sm.set_shader_parameter("alpha_fade", 1.0)
	var cil := CylinderMesh.new()
	cil.top_radius = raio * 0.35
	cil.bottom_radius = raio * 0.35
	cil.height = 14.0
	cil.radial_segments = 16
	cil.rings = 1
	cil.cap_top = false
	cil.cap_bottom = false
	cil.material = sm
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 7.0
	mi.scale = Vector3(0.2, 1.0, 0.2)
	add_child(mi)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 1.0), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(mi, "scale", Vector3(0.05, 1.0, 0.05), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

## Plano deitado 3 cm acima do chão com um dos shaders procedurais.
func _plano(sh: Shader, lado: float) -> void:
	_shader = ShaderMaterial.new()
	_shader.shader = sh
	var pm := PlaneMesh.new()
	pm.size = Vector2(lado, lado)
	pm.material = _shader
	var mi := MeshInstance3D.new()
	mi.name = "Chao"
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.03
	add_child(mi)

func _physics_process(delta: float) -> void:
	_t += delta
	if estilo == "corte":
		_correr()
		return
	if duracao <= 0.0:
		if not _feito and _t > 0.02:   # 1 passo de física para a área ver as hurtboxes
			_feito = true
			_acertar()
		if _t > (RACHAS_FICAM if estilo == "onda" else 0.45):
			queue_free()
		return
	if _t >= _prox_tick and _t > 0.02:
		_prox_tick = _t + tick
		_acertar()
	if _t >= duracao:
		queue_free()

## Meia-lua do guerreiro: anda para a frente (-Z local), cresce, some no fim; corta quem ela alcança.
func _correr() -> void:
	var u := clampf(_t / CORTE_DUR, 0.0, 1.0)
	var d := alcance * (1.0 - pow(1.0 - u, 2.0))
	var esc := lerpf(LUA_ESCALA.x, LUA_ESCALA.y, u)
	var a := 1.0 - smoothstep(0.65, 1.0, u)
	for lua: Node3D in [_lua, _lua2]:
		if lua == null:
			continue
		lua.position.z = -d if lua == _lua else -d * 0.92   # a segunda vem logo atrás
		lua.scale = Vector3.ONE * esc * (1.0 if lua == _lua else 0.85)
		for mi in lua.get_children():
			if mi is MeshInstance3D:
				(mi as MeshInstance3D).transparency = 1.0 - a
	while _rasgo + RASGO_PASSO <= d:   # o chão rasga atrás da meia-lua: fissuras, pedras e poeira
		_rasgo += RASGO_PASSO
		var pt := to_global(Vector3(0, 0, -_rasgo))
		var pai := get_parent()
		Vfx.rachaduras(pai, pt, 1.1 + _rasgo * 0.05, 1.4)
		Vfx.detritos(pai, pt, 0.7, 6)
		Vfx.poeira(pai, pt, 1.0, Color(0.4, 0.34, 0.27), 8)
	if u >= 1.0 and not _fim_corte:   # estouro no fim do caminho
		_fim_corte = true
		var pf := to_global(Vector3(0, 1.0, -d))
		Vfx.brilho(get_parent(), pf, cor, 3.0, 0.3)
		Vfx.faiscas(get_parent(), pf, cor, 36, 2.2)
	if not _tremeu and tremor > 0.0:
		_tremeu = true
		CameraShake3D.shake(get_tree(), tremor, global_position, raio_tremor)
	if _t > 0.02:
		for ar in get_overlapping_areas():
			var h := ar as Hurtbox3D
			if h == null or not h.vivo() or h.dono == conjurador or h.dono in _ja:
				continue
			if not alvos.is_empty() and not (h.dono in alvos):
				continue
			var lp := to_local(h.dono.global_position)
			if -lp.z > d + 0.8 or -lp.z < -0.8 or absf(lp.x) > raio * esc + 0.4:
				continue
			_ja.append(h.dono)
			h.receber(dano, global_position + global_basis.z * 2.0, true)
			var pt := h.dono.global_position + Vector3(0, 1.0, 0)
			Vfx.faiscas(get_parent(), pt, cor, 30, 1.8)
			Vfx.brilho(get_parent(), pt, Color(1.0, 0.6, 0.2), 1.0, 0.2)
			Vfx.explosao_fogo(get_parent(), pt, 0.9)
			CameraShake3D.shake(get_tree(), 0.25, pt, 30.0)
	if _t > CORTE_DUR + 0.15:
		queue_free()

func _acertar() -> void:
	var centro := global_position
	if tremor > 0.0 and not (_tremeu and estilo == "circulo"):   # mago: nos ticks quem treme são as colunas
		CameraShake3D.shake(get_tree(), tremor * 0.25 if _tremeu else tremor, centro, raio_tremor)
	_tremeu = true
	var pontos: Array = []   # mago: colunas de energia sob os atingidos e em lugares sorteados
	var ja := []
	for a in get_overlapping_areas():
		var h := a as Hurtbox3D
		if h == null or not h.vivo() or h.dono == conjurador or h.dono in ja:
			continue
		if not alvos.is_empty() and not (h.dono in alvos):
			continue
		var v := h.dono.global_position - centro
		v.y = 0.0
		if v.length() > raio + 0.6:   # a cápsula pode encostar na borda do cilindro: confere o raio de verdade
			continue
		ja.append(h.dono)
		h.receber(dano, centro, estilo == "onda")   # terremoto: com hitstop e empurrão forte
		if estilo == "onda":
			_arremessar(h.dono, centro)
		pontos.append(Vector3(h.dono.global_position.x, centro.y, h.dono.global_position.z))
	if estilo == "circulo" and duracao > 0.0:
		for i in COLUNAS_SORTEADAS:
			var a := randf() * TAU
			var d := sqrt(randf()) * raio * 0.9
			pontos.append(centro + Vector3(cos(a) * d, 0.0, sin(a) * d))
		for p: Vector3 in pontos.slice(0, COLUNAS_MAX):
			var b := MageTickBurst.CENA.instantiate() as MageTickBurst
			get_parent().add_child(b)
			b.global_position = p
			b.play(cor)

## Terremoto: joga o inimigo para cima e para fora (não vale para chefes e monstros grandes).
func _arremessar(e: Node3D, centro: Vector3) -> void:
	if not is_instance_valid(e) or e.get("fase") != null or float(e.get("altura") if e.get("altura") != null else 0.0) > 4.0:
		return
	var fora := e.global_position - centro
	fora.y = 0.0
	fora = fora.normalized() * 1.4 if fora.length() > 0.05 else Vector3.ZERO
	var y0 := e.global_position.y
	e.set_physics_process(false)
	var tw := e.create_tween()
	tw.tween_property(e, "global_position", e.global_position + fora * 0.6 + Vector3(0, ARREMESSO, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(e, "rotation:x", deg_to_rad(-25.0), 0.3)
	tw.tween_property(e, "global_position", Vector3(e.global_position.x, y0, e.global_position.z) + fora, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(e, "rotation:x", 0.0, 0.32)
	tw.tween_callback(func():
		e.set_physics_process(true)
		Vfx.poeira(e.get_parent(), e.global_position, 1.2, Color(0.6, 0.5, 0.4), 8))
