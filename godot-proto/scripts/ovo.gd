extends Node3D
class_name MissaoOvo
## Missão do Ovo de Ouro (personagem nível 10 com classe): o Rei manda vencer uma vila inimiga
## (mago: caveiras, guerreiro: orcs, lanceiro: golems, arqueiro: lobisomens). Vencidos todos, abre um
## portal para a Floresta Encantada: praia com escorpiões e larvas, trilha de árvores gigantes com aranhas
## que descem das teias, casa na árvore da bruxa, vulcão do Minotauro Dark. Vencido o Minotauro, o ovo
## sai do vulcão e vai para a mão do personagem; outro portal leva de volta para a aldeia e o Rei abre o
## ovo: nasce o filhote do pet.

const VILA_DA_CLASSE := {"mago": "cemiterio", "guerreiro": "orcs", "lanceiro": "golems", "arqueiro": "escuridao"}
const O := "res://models/ovo/"
const E := Vector3(-1250, 0, 1500)      # Floresta Encantada (fora do mapa)
const V := Vector3(-950, 0, 1500)       # Vulcão
const PRAIA := Vector3(0, 0, 130)       # pontos relativos a E
const CASA := Vector3(0, 0, -70)
const ALTURA_CASA := 12.0
const TAM_OVO := 0.75                   # tamanho do ovo na mão (1 = 42 cm de altura)
const TOPO_TEIA := 21.0                 # altura das teias entrelaçadas no alto das árvores
var _cena_ovo: Node3D = null            # ovo voando do vulcão até a mão (a câmera acompanha)
var _cena_t := 0.0
var _cratera := V + Vector3(0, 45, -70)   # topo do vulcão (medido no modelo)

var jogo: Node
var mundo: Mundo
var etapa := ""                         # "", vila, praia, floresta, bruxa, vulcao, volta, entregar, feito
var vila := ""
var _area: Node3D
var _portal: Node3D
var _portal_destino := ""
var _inimigos: Array = []
var _aranhas: Array = []                # [inimigo, fio, descendo?]
var _botao: Button
var _ovo_mao: Node3D
var _escondidos: Array = []
var _t := 0.0

func iniciar(j: Node) -> void:
	jogo = j
	mundo = j.mundo
	_botao = jogo._botao_acao("SUBIR", -260.0, -440.0, false, 70.0)
	jogo.botao_contexto(_botao, 2)
	_botao.visible = false
	_botao.pressed.connect(_subir)

## Nome da vila para o texto do Rei.
func nome_vila(id: String) -> String:
	return String(mundo.REGIOES[id].vila) + " (" + String(mundo.REGIOES[id].nome) + ")"

func aceitar() -> void:
	vila = VILA_DA_CLASSE.get(jogo.classe, "orcs")
	etapa = "vila"
	jogo.say("Missão do Ovo de Ouro: vença todos os inimigos da %s." % mundo.REGIOES[vila].vila, 6.0)
	jogo._save()

## Depois de carregar o jogo no meio da Floresta Encantada, volta para o portal da vila.
func restaurar(e: String, v: String) -> void:
	vila = v
	etapa = e
	if etapa in ["praia", "floresta", "bruxa", "vulcao", "volta"]:
		etapa = "vila"
	if etapa == "entregar":
		_segurar_ovo.call_deferred()

var restantes := -1   # inimigos vivos da vila da missão (aparece no INFO)

func _lista_vila() -> Array:
	var r: Node = mundo.regioes.get(vila)
	var c: Vector3 = mundo.REGIOES[vila].centro if vila != "" else Vector3.ZERO
	var l: Array = []
	for e in jogo.enemies:
		if is_instance_valid(e) and not e._dead and r != null and r.is_ancestor_of(e):
			if e.global_position.y < -8.0 or e.global_position.distance_to(c) > 320.0:   # caiu do mapa ou se perdeu: não conta
				e.queue_free()
				continue
			l.append(e)
	return l

func _vivos_da_vila() -> int:
	return _lista_vila().size()

## Faróis de luz em cima dos últimos inimigos da vila (para achar quem falta).
func _farois(lista: Array) -> void:
	if lista.size() > 6:
		return
	for e in lista:
		if e.get_node_or_null("Farol") != null:
			continue
		var f := MeshInstance3D.new()
		f.name = "Farol"
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 40.0
		f.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.25, 0.15, 0.7)
		m.disable_fog = true   # a neblina das florestas escondia a luz
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		f.material_override = m
		f.position.y = 22.0
		f.top_level = false
		e.add_child(f)

func _process(delta: float) -> void:
	if jogo == null:
		return
	_t += delta
	if _cena_ovo != null and is_instance_valid(_cena_ovo):   # câmera da cena do vulcão: olha o ovo e chega mais perto
		_cena_t += delta
		var alvo_cam := _cena_ovo.global_position + Vector3(10, 4, 12) if _cena_t > 2.9 else V + Vector3(18, 9, 25)
		jogo.cam.global_position = jogo.cam.global_position.lerp(alvo_cam, minf(1.0, 2.0 * delta))
		jogo.cam.look_at(_cena_ovo.global_position)
	var pj: Vector3 = jogo.player.global_position
	match etapa:
		"vila":
			var lista := _lista_vila()
			if restantes >= 0 and lista.size() < restantes and lista.size() > 0:
				jogo.say("Faltam %d inimigo%s na %s." % [lista.size(), "" if lista.size() == 1 else "s", mundo.REGIOES[vila].vila], 3.0)
				if lista.size() <= 6 and restantes > 6:
					jogo.say("Os últimos inimigos estão marcados com uma luz vermelha!", 4.0)
			restantes = lista.size()
			_farois(lista)
			if _portal == null and lista.is_empty():
				var c: Vector3 = mundo.REGIOES[vila].centro
				_portal = _criar_portal(c + Vector3(0, 0, 6), Color(0.6, 0.3, 1.0))
				_portal_destino = "praia"
				jogo.say("A vila foi vencida! Um PORTAL se abriu no meio dela.", 6.0)
		"praia":
			_inimigos = _inimigos.filter(func(e): return is_instance_valid(e) and not e._dead)
			if _inimigos.is_empty():
				etapa = "floresta"
				jogo.say("A praia está livre. Siga a trilha para dentro da Floresta Encantada... cuidado com o alto das árvores.", 6.0)
		"floresta":
			_aranhas_descem(pj)
			var vivas := 0
			for a: Array in _aranhas:
				if is_instance_valid(a[0]) and not a[0]._dead:
					vivas += 1
			if vivas == 0:
				etapa = "bruxa"
				jogo.say("As aranhas foram vencidas. Lá no fim da trilha, no alto de uma árvore... uma casa!", 6.0)
		"vulcao":
			var b = jogo.boss
			if b != null and is_instance_valid(b) and b._dead and _ovo_mao == null and _portal == null:
				_ovo_do_vulcao()
	# botão SUBIR perto do tronco da casa na árvore
	var perto_casa := etapa == "bruxa" and _area != null and pj.distance_to(E + CASA + Vector3(0, 0, 4)) < 5.0
	_botao.visible = perto_casa and jogo._dentro == ""
	if _portal != null and is_instance_valid(_portal):
		_portal.rotation.y += delta * 0.6
		if pj.distance_to(_portal.global_position) < 2.6:
			_entrar_portal()

# ---------- portais e viagens ----------
func _criar_portal(pos: Vector3, cor: Color) -> Node3D:
	var p := Node3D.new()
	add_child(p)
	p.global_position = pos
	var anel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.6
	t.outer_radius = 1.95
	t.rings = 32
	anel.mesh = t
	var ma := StandardMaterial3D.new()
	ma.albedo_color = cor
	ma.emission_enabled = true
	ma.emission = cor
	ma.emission_energy_multiplier = 2.5
	anel.material_override = ma
	anel.rotation.x = PI * 0.5
	anel.position.y = 2.1
	p.add_child(anel)
	var disco := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 1.6
	cyl.height = 0.05
	disco.mesh = cyl
	var md := StandardMaterial3D.new()
	md.albedo_color = Color(cor.r, cor.g, cor.b, 0.55)
	md.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	md.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disco.material_override = md
	disco.rotation.x = PI * 0.5
	disco.position.y = 2.1
	p.add_child(disco)
	var faisca := CPUParticles3D.new()
	faisca.amount = 40
	faisca.lifetime = 1.5
	faisca.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	faisca.emission_ring_radius = 1.8
	faisca.emission_ring_inner_radius = 1.5
	faisca.emission_ring_height = 0.1
	faisca.emission_ring_axis = Vector3(0, 0, 1)
	faisca.position.y = 2.1
	faisca.gravity = Vector3.ZERO
	faisca.initial_velocity_max = 0.6
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.albedo_color = cor.lightened(0.4)
	q.material = mq
	faisca.mesh = q
	p.add_child(faisca)
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 2.0
	luz.omni_range = 9.0
	luz.position.y = 2.1
	p.add_child(luz)
	Som.efeito("magia", pos, 6.0, 60.0)
	return p

func _entrar_portal() -> void:
	var destino := _portal_destino
	_portal.queue_free()
	_portal = null
	Som.efeito("magia", null, 2.0)
	var fade := ColorRect.new()
	fade.color = Color(0.4, 0.2, 0.8, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jogo.get_node("HUD").add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.5)
	tw.tween_callback(func(): _ir_para(destino))
	tw.tween_property(fade, "color:a", 0.0, 0.8)
	tw.tween_callback(fade.queue_free)

func _ir_para(destino: String) -> void:
	match destino:
		"praia":
			_montar_floresta()
			etapa = "praia"
			_teleporte(E + PRAIA)
			jogo.say("FLORESTA ENCANTADA\nA praia está cheia de escorpiões e larvas!", 6.0)
		"vulcao":
			_montar_vulcao()
			etapa = "vulcao"
			_teleporte(V + Vector3(0, 0, 35))
			jogo.say("O VULCÃO\nO Minotauro Dark guarda o Ovo de Ouro!", 6.0)
		"aldeia":
			_teleporte(Vector3(0, 0, -6))
			etapa = "entregar"
			mundo.livre = false
			if _area != null:
				_area.queue_free()
				_area = null
			jogo.say("De volta à aldeia! Leve o Ovo de Ouro ao Rei, no castelo.", 6.0)
			jogo._save()

func _teleporte(p: Vector3) -> void:
	var pl: Node3D = jogo.player
	pl.global_position = p + Vector3(0, 0.3, 0)
	pl.velocity = Vector3.ZERO
	mundo._ok = p
	jogo.cam.global_position = p + jogo._cam_off
	if jogo.pet != null and is_instance_valid(jogo.pet):
		jogo.pet.global_position = p + Vector3(1.5, 0.5, 1.5)

# ---------- Floresta Encantada ----------
func _chao(pai: Node3D, centro: Vector3, tam: float, cor: Color, tex := "res://assets/textures/ground/Grass001/Grass001_1K-JPG_Color.jpg") -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(tam, tam)
	m.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load(tex)
	mt.albedo_color = cor
	mt.uv1_triplanar = true
	mt.uv1_world_triplanar = true
	mt.uv1_scale = Vector3.ONE * 0.25
	mt.roughness = 1.0
	m.material_override = mt
	m.position = centro
	pai.add_child(m)
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(tam, 1.0, tam)
	cs.shape = bx
	cs.position = centro + Vector3(0, -0.5, 0)
	corpo.add_child(cs)
	pai.add_child(corpo)

func _montar_floresta() -> void:
	if _area != null:
		_area.queue_free()
	mundo.livre = true
	_area = Node3D.new()
	_area.name = "FlorestaEncantada"
	add_child(_area)
	_chao(_area, E, 420.0, Color(0.35, 0.6, 0.45))
	# praia: areia, mar e ondas
	var areia := MeshInstance3D.new()
	var pa := PlaneMesh.new()
	pa.size = Vector2(420, 70)
	areia.mesh = pa
	var ma := StandardMaterial3D.new()
	ma.albedo_texture = load("res://assets/textures/ground/Ground080/Ground080_Color.jpg")
	ma.albedo_color = Color(0.95, 0.85, 0.65)
	ma.uv1_triplanar = true
	ma.uv1_world_triplanar = true
	ma.uv1_scale = Vector3.ONE * 0.3
	areia.material_override = ma
	areia.position = E + Vector3(0, 0.02, 140)
	_area.add_child(areia)
	var mar := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 200)
	mar.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.1, 0.45, 0.6, 0.85)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.roughness = 0.1
	mm.metallic_specular = 0.8
	mar.material_override = mm
	mar.position = E + Vector3(0, 0.08, 270)
	_area.add_child(mar)
	var limite := StaticBody3D.new()   # paredes invisíveis: o mar e as bordas
	for d: Array in [[Vector3(0, 2, 172), Vector3(420, 6, 2)], [Vector3(-60, 2, 0), Vector3(2, 6, 420)], [Vector3(60, 2, 0), Vector3(2, 6, 420)], [Vector3(0, 2, -110), Vector3(420, 6, 2)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = d[1]
		cs.shape = bx
		cs.position = E + d[0]
		limite.add_child(cs)
	_area.add_child(limite)
	# palmeiras e pedras na praia
	for k in 14:
		var x := -50.0 + k * 7.5
		mundo._por(_area, "res://assets/nature/quaternius/" + ("Rock_Medium_%d.gltf" % (k % 3 + 1) if k % 3 == 0 else "TwistedTree_%d.gltf" % (k % 5 + 1)), E + Vector3(x + randf_range(-2, 2), 0, 112 + randf_range(-4, 6)), 1.4 if k % 3 == 0 else 7.0, false)
	# trilha de terra e árvores gigantes dos dois lados
	Construcoes.caminho(_area, E + Vector3(0, 0, 112), E + CASA + Vector3(0, 0, 6), 4.0)
	var lista := []
	for k in 70:
		var z := 115.0 - k * 2.8
		var lado := -1.0 if k % 2 == 0 else 1.0
		var x := lado * randf_range(7.0, 45.0)
		lista.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(26.0, 40.0)), E + Vector3(x, 0, z)))
	mundo._multi(_area, "res://assets/nature/quaternius/CommonTree_1.gltf", lista.slice(0, 35), Color(0.6, 0.95, 0.75))
	mundo._multi(_area, "res://assets/nature/quaternius/TwistedTree_2.gltf", lista.slice(35), Color(0.75, 0.85, 1.0))
	var bichos := CPUParticles3D.new()   # pirilampos mágicos azuis
	bichos.amount = 120
	bichos.lifetime = 6.0
	bichos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bichos.emission_box_extents = Vector3(40, 6, 90)
	bichos.position = E + Vector3(0, 4, 30)
	bichos.gravity = Vector3.ZERO
	bichos.initial_velocity_max = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.albedo_color = Color(0.5, 0.9, 1.0)
	q.material = mq
	bichos.mesh = q
	_area.add_child(bichos)
	# escorpiões e larvas na praia
	_inimigos.clear()
	for k in 10:
		var p := E + PRAIA + Vector3(randf_range(-28, 28), 0, randf_range(-14, 14))
		if p.distance_to(E + PRAIA) < 8.0:
			p += Vector3(10, 0, 0)
		var e: CharacterBody3D
		if k % 2 == 0:
			e = mundo._monstro(_area, mundo._cena(O + "escorpiao.glb"), p, 1.3, 60, 10, 3.0)
			e.voz = "grunhido"
		else:
			var larva: Node3D = mundo._cena("res://models/monstros/GreenBlob.gltf")
			var verde := StandardMaterial3D.new()
			verde.albedo_color = Color(0.7, 0.85, 0.35)
			verde.roughness = 0.6
			for mi: MeshInstance3D in larva.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = verde
			e = mundo._monstro(_area, larva, p, 0.9, 40, 8, 2.2)
			e.voz = "grunhido"
		e.raio_guarda = 16.0
		_inimigos.append(e)
	# aranhas penduradas nas teias, lá no alto da trilha
	_aranhas.clear()
	for k in 7:
		var p2 := E + Vector3(-3.0 if k % 2 == 0 else 3.0, 0, 92.0 - k * 20.0)
		var a: CharacterBody3D = mundo._monstro(_area, mundo._cena(O + "aranha.glb"), p2, 1.4, 70, 12, 4.0)
		a.voz = "rugido"
		a.set_physics_process(false)
		a.global_position = p2 + Vector3(0, TOPO_TEIA - 1.0, 0)
		var fio := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.015
		cm.bottom_radius = 0.015
		cm.height = 1.0
		fio.mesh = cm
		var mf := StandardMaterial3D.new()
		mf.albedo_color = Color(0.95, 0.95, 1.0, 0.7)
		mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fio.mesh.material = mf
		_area.add_child(fio)
		_aranhas.append([a, fio, false, p2])
	_teias()
	# casa na árvore: tronco gigante, plataforma, escada e a casa; a bruxa lá em cima
	var base := E + CASA
	var tronco := MeshInstance3D.new()
	var ct := CylinderMesh.new()
	ct.top_radius = 2.2
	ct.bottom_radius = 3.0
	ct.height = ALTURA_CASA
	tronco.mesh = ct
	tronco.material_override = Construcoes.mat(Color(0.4, 0.28, 0.18))
	tronco.position = base + Vector3(0, ALTURA_CASA * 0.5, -2)
	_area.add_child(tronco)
	Construcoes.caixa(_area, base + Vector3(0, ALTURA_CASA, -2), Vector3(10, 0.4, 10), Construcoes.mat(Color(0.5, 0.36, 0.22)))
	var piso := StaticBody3D.new()   # chão firme da plataforma (sem ele o personagem caía lá de cima)
	var cs_p := CollisionShape3D.new()
	var bx_p := BoxShape3D.new()
	bx_p.size = Vector3(10, 0.4, 10)
	cs_p.shape = bx_p
	cs_p.position = base + Vector3(0, ALTURA_CASA, -2)
	piso.add_child(cs_p)
	_area.add_child(piso)
	for k in int(ALTURA_CASA / 0.6):   # escada de degraus no tronco
		Construcoes.caixa(_area, base + Vector3(0, 0.4 + k * 0.6, 1.1), Vector3(1.2, 0.08, 0.15), Construcoes.mat(Color(0.35, 0.24, 0.14)))
	for s2: float in [-1.0, 1.0]:
		Construcoes.tora(_area, base + Vector3(s2 * 0.6, 0, 1.15), base + Vector3(s2 * 0.6, ALTURA_CASA + 0.5, 1.15), 0.05, Construcoes.mat(Color(0.3, 0.2, 0.12)))
	var casa: Node3D = mundo._por(_area, O + "casa_arvore.glb", base + Vector3(0, ALTURA_CASA + 0.2, -4.5), 10.0, false, PI)
	casa.name = "CasaArvore"
	var bruxa: Node3D = mundo._por(_area, O + "bruxa.glb", base + Vector3(1.8, ALTURA_CASA + 0.2, 1.0), 1.7, false, 0.0)
	bruxa.name = "Bruxa"
	var ap := Fit.find_node_of(bruxa, "AnimationPlayer") as AnimationPlayer
	Fit.play(ap, Fit.find_anim(ap, ["idle"]))
	var nome := Label3D.new()
	nome.text = "Bruxa da Floresta"
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.font_size = 40
	nome.outline_size = 10
	nome.modulate = Color(0.75, 0.55, 1.0)
	nome.position = base + Vector3(1.8, ALTURA_CASA + 2.6, 1.0)
	_area.add_child(nome)

## Teias entrelaçadas no alto das árvores, por cima da trilha (é de lá que as aranhas descem).
func _teias() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(128, 128)
	for k in 12:   # fios que saem do meio
		var a := TAU * k / 12.0
		for r in range(0, 126):
			var p := c + Vector2(cos(a), sin(a)) * r
			img.set_pixelv(p, Color(1, 1, 1, 0.9))
	for anel in range(10, 126, 11):   # espiral de fios
		for k in 360:
			var a := TAU * k / 360.0
			var r := anel + 4.0 * sin(a * 6.0)
			var p := c + Vector2(cos(a), sin(a)) * r
			if p.x >= 0 and p.y >= 0 and p.x < 256 and p.y < 256:
				img.set_pixelv(p, Color(1, 1, 1, 0.75))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(0.95, 0.95, 1.0, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 34:
		var t := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var tam := randf_range(7.0, 13.0)
		qm.size = Vector2(tam, tam)
		t.mesh = qm
		t.material_override = m
		t.position = E + Vector3(randf_range(-14.0, 14.0), TOPO_TEIA + randf_range(-1.5, 3.0), 110.0 - k * 5.0)
		t.rotation = Vector3(-PI * 0.5 + randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.4, 0.4))
		_area.add_child(t)

func _aranhas_descem(pj: Vector3) -> void:
	for a: Array in _aranhas:
		var e = a[0]
		if not is_instance_valid(e):
			continue
		var chao: Vector3 = a[3]
		var fio = a[1]   # (some quando a aranha chega no chão)
		if not a[2] and Vector2(pj.x - chao.x, pj.z - chao.z).length() < 16.0:
			a[2] = true   # a aranha desce da teia
			Som.efeito("rugido", e.global_position, 2.0, 60.0)
			var tw := create_tween()
			tw.tween_property(e, "global_position:y", chao.y + 0.1, 2.2).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func():
				if is_instance_valid(e):
					e.set_physics_process(true)
					e.raio_guarda = 40.0
				if is_instance_valid(fio):
					fio.queue_free())
		if is_instance_valid(fio):   # fio de teia do galho até a aranha
			var topo := chao.y + TOPO_TEIA + 0.5
			var y: float = e.global_position.y + 0.8
			fio.global_position = Vector3(e.global_position.x, (topo + y) * 0.5, e.global_position.z)
			fio.scale.y = maxf(0.1, topo - y)

func _subir() -> void:
	_botao.visible = false
	var pl: Node3D = jogo.player
	pl.set_physics_process(false)
	var base := E + CASA
	Fit.play(pl._ap, pl._run)
	var tw := create_tween()
	tw.tween_property(pl, "global_position", base + Vector3(0, 0.3, 1.6), 0.5)
	tw.tween_property(pl, "global_position", base + Vector3(0, ALTURA_CASA + 0.5, 1.6), 2.4)
	tw.tween_property(pl, "global_position", base + Vector3(0, ALTURA_CASA + 0.4, 0.4), 0.5)
	tw.tween_callback(func():
		pl.set_physics_process(true)
		Fit.play(pl._ap, pl._idle)
		_falar_bruxa())

func _falar_bruxa() -> void:
	jogo._dialogo_rei("Então você venceu as minhas aranhas... Mas ainda não terminou, %s. O Ovo de Ouro está no coração do VULCÃO, guardado pelo MINOTAURO DARK. Vença-o e o ovo será seu. Eu abro o caminho." % jogo._titulo(), [
		{"t": "Ir para o vulcão", "cb": func():
			jogo._fechar()
			_portal = _criar_portal(E + CASA + Vector3(-3, ALTURA_CASA + 0.2, 1.0), Color(1.0, 0.4, 0.1))
			_portal_destino = "vulcao"}], "Bruxa da Floresta")

# ---------- Vulcão ----------
func _montar_vulcao() -> void:
	if _area != null:
		_area.queue_free()
	mundo.livre = true
	_area = Node3D.new()
	_area.name = "Vulcao"
	add_child(_area)
	_chao(_area, V, 220.0, Color(0.32, 0.25, 0.22), "res://assets/textures/ground/Rock030/Rock030_Color.jpg")
	var vul: Node3D = mundo._por(_area, O + "vulcao.glb", V + Vector3(0, 0, -70), 55.0, false, 0.0)
	vul.name = "Vulcao"
	_cratera = vul.global_position + Vector3(0, 33.0, 0)   # boca da cratera (o modelo tem a base larga: o topo fica a ~33 m)
	for k in 30:   # rochas vulcânicas espalhadas
		mundo._por(_area, "res://assets/nature/quaternius/Rock_Medium_%d.gltf" % (k % 3 + 1), V + Vector3(randf_range(-55, 55), 0, randf_range(-40, 50)), randf_range(1.0, 4.0), false, 1000.0, Color(0.35, 0.28, 0.26))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.45, 0.15)
	luz.light_energy = 3.0
	luz.omni_range = 40.0
	luz.position = V + Vector3(0, 30, -60)
	_area.add_child(luz)
	var cinzas := CPUParticles3D.new()
	cinzas.amount = 150
	cinzas.lifetime = 5.0
	cinzas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cinzas.emission_box_extents = Vector3(40, 2, 40)
	cinzas.position = V + Vector3(0, 2, 0)
	cinzas.gravity = Vector3(0, 0.8, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.albedo_color = Color(1.0, 0.55, 0.2)
	q.material = mq
	cinzas.mesh = q
	_area.add_child(cinzas)
	var limite := StaticBody3D.new()
	for d: Array in [[Vector3(0, 2, 60), Vector3(220, 6, 2)], [Vector3(-60, 2, 0), Vector3(2, 6, 220)], [Vector3(60, 2, 0), Vector3(2, 6, 220)], [Vector3(0, 2, -45), Vector3(220, 6, 2)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = d[1]
		cs.shape = bx
		cs.position = V + d[0]
		limite.add_child(cs)
	_area.add_child(limite)
	# o Minotauro Dark agora mora aqui (não invade mais a aldeia)
	var b := CharacterBody3D.new()
	b.set_script(jogo.BOSS)
	b.collision_mask = 3
	b.setup(jogo.MINOTAURO, jogo.player, jogo, jogo.boss_derrotas + 1)
	b.position = V + Vector3(0, 0, -15)
	_area.add_child(b)
	b.killed.connect(jogo._chefe_morreu.bind(b))
	jogo.enemies.append(b)
	jogo.boss = b

## O ovo sobe da lava do vulcão, vem voando e para na mão do personagem.
## Cena: o vulcão explode em lava, o ovo de ouro sobe brilhando da cratera e voa até a mão do personagem
## (a câmera mostra a cratera e depois acompanha o ovo).
func _ovo_do_vulcao() -> void:
	var cratera := _cratera
	jogo._cena_rei_fase = "livre"   # a câmera fica por conta desta cena
	jogo.get_node("HUD").visible = false
	jogo.player.set_physics_process(false)
	Fit.play(jogo.player._ap, jogo.player._idle)
	var lava := CPUParticles3D.new()   # explosão de lava na cratera
	lava.amount = 160
	lava.lifetime = 2.4
	lava.one_shot = true
	lava.explosiveness = 0.85
	lava.direction = Vector3.UP
	lava.spread = 35.0
	lava.initial_velocity_min = 10.0
	lava.initial_velocity_max = 22.0
	lava.gravity = Vector3(0, -14, 0)
	lava.scale_amount_min = 3.0
	lava.scale_amount_max = 6.0
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.4)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.albedo_color = Color(1.0, 0.45, 0.08)
	q.material = mq
	lava.mesh = q
	_area.add_child(lava)
	lava.global_position = cratera
	lava.emitting = true
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.5, 0.15)
	luz.light_energy = 8.0
	luz.omni_range = 60.0
	_area.add_child(luz)
	luz.global_position = cratera + Vector3(0, 4, 0)
	Som.efeito("trovao", null, 4.0)
	var ovo := _modelo_ovo()
	_area.add_child(ovo)
	ovo.global_position = cratera - Vector3(0, 3, 0)
	ovo.scale = Vector3.ONE * 5.0   # grande lá em cima, para dar para ver de longe
	_cena_ovo = ovo
	_cena_t = 0.0
	jogo.cam.global_position = V + Vector3(18, 9, 25)
	jogo.say("O OVO DE OURO saiu do vulcão!", 5.0)
	var mao: Vector3 = jogo.player.global_position + Vector3(0, 1.3, 0)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func(): Som.efeito("magia", null, 4.0))
	tw.tween_property(ovo, "global_position", cratera + Vector3(0, 12, 0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_method(func(k: float):
		var p := (cratera + Vector3(0, 12, 0)).lerp(mao, k)
		p.y += sin(k * PI) * 10.0   # faz um arco no céu
		ovo.global_position = p
		ovo.scale = Vector3.ONE * lerpf(5.0, TAM_OVO, k)
		ovo.rotation.y = k * TAU * 2.0, 0.0, 1.0, 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		jogo.flash(mao, Color(1.0, 0.85, 0.4), 1.5, 0.4)
		ovo.queue_free()
		_cena_ovo = null
		lava.queue_free()
		luz.queue_free()
		jogo._cena_rei_fase = ""
		jogo.get_node("HUD").visible = true
		jogo.player.set_physics_process(true)
		_segurar_ovo()
		etapa = "volta"
		_portal = _criar_portal(jogo.player.global_position + Vector3(0, 0, 6), Color(0.3, 0.8, 1.0))
		_portal_destino = "aldeia"
		jogo.say("Um portal de volta para a aldeia se abriu!", 5.0))

func _modelo_ovo() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	m.mesh = s
	m.scale = Vector3(0.32, 0.42, 0.32)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.85, 0.62, 0.18)
	mt.metallic = 0.9
	mt.roughness = 0.25
	mt.emission_enabled = true
	mt.emission = Color(0.6, 0.4, 0.05)
	mt.emission_energy_multiplier = 0.6
	m.material_override = mt
	n.add_child(m)
	var brilho := CPUParticles3D.new()
	brilho.amount = 12
	brilho.lifetime = 1.2
	brilho.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	brilho.emission_sphere_radius = 0.2
	brilho.gravity = Vector3(0, 0.3, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.albedo_color = Color(1.0, 0.85, 0.4)
	q.material = mq
	brilho.mesh = q
	n.add_child(brilho)
	return n

## Ovo na mão: mago no lugar do orbe/chama, guerreiro e lanceiro largam o escudo, arqueiro na mão livre.
func _segurar_ovo() -> void:
	var sk := Fit.find_node_of(jogo.player.model, "Skeleton3D") as Skeleton3D
	if sk == null:
		return
	var mao := "hand_r" if jogo.classe == "arqueiro" else "hand_l"
	_escondidos.clear()
	for ba: BoneAttachment3D in sk.find_children("*", "BoneAttachment3D", false, false):
		if ba.bone_name == mao or (mao == "hand_l" and ba.bone_name == "lowerarm_l"):
			if ba.visible:
				ba.visible = false
				_escondidos.append(ba)
	for velho in sk.find_children("OvoMao", "BoneAttachment3D", false, false):
		velho.free()
	var ba2 := BoneAttachment3D.new()
	ba2.name = "OvoMao"
	ba2.bone_name = mao
	sk.add_child(ba2)
	_ovo_mao = _modelo_ovo()
	_ovo_mao.position = Vector3(0, 0.1, 0.07)
	_ovo_mao.scale = Vector3.ONE * TAM_OVO / maxf(jogo.player.model.scale.x, 0.01)
	ba2.add_child(_ovo_mao)

## O Rei abriu o ovo: some da mão do personagem.
func entregue() -> void:
	var sk := Fit.find_node_of(jogo.player.model, "Skeleton3D") as Skeleton3D
	if sk != null:
		for b in sk.find_children("OvoMao", "BoneAttachment3D", false, false):
			b.queue_free()
	_ovo_mao = null
	for ba in _escondidos:
		if is_instance_valid(ba):
			ba.visible = true
	_escondidos.clear()
	etapa = "feito"
