extends RefCounted
class_name DevMenu
## Área de desenvolvedor (MENU > DEV): atalhos para testar tudo sem jogar do começo.
## Usa as janelas do jogo (main._abrir). O que muda personagem, nível, itens e pet é salvo como no jogo normal;
## imortal e sem recarga valem só até fechar o jogo.

const CLASSE_NOME := {"guerreiro": "Guerreiro", "lanceiro": "Lanceiro", "arqueiro": "Arqueiro", "mago": "Mago"}

## Senha da área de desenvolvedor: só o hash SHA-256 fica no código (o patch é público no GitHub).
const SENHA_SHA := "ea819eec76d2aaec14277ed7c525a65da368513a2c6e8437d4d3ee7932ae9eb5"
static var liberado := false   # senha certa vale até fechar o jogo

## Botão DEV: pede a senha (uma vez por sessão) e abre a área.
static func pedir_senha(j: Node) -> void:
	if liberado:
		abrir(j)
		return
	var hud := j.get_node("HUD") as CanvasLayer
	var fundo := ColorRect.new()   # escurece a tela e bloqueia o toque atrás
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(fundo)
	var caixa := PanelContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	caixa.position = Vector2(-300, 120)
	caixa.custom_minimum_size = Vector2(600, 0)
	fundo.add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	caixa.add_child(v)
	var titulo := Label.new()
	titulo.text = "Área de desenvolvedor: digite a senha"
	titulo.add_theme_font_size_override("font_size", 30)
	v.add_child(titulo)
	var campo := LineEdit.new()
	campo.secret = true
	campo.placeholder_text = "Senha"
	campo.add_theme_font_size_override("font_size", 34)
	campo.custom_minimum_size = Vector2(0, 70)
	v.add_child(campo)
	var aviso := Label.new()
	aviso.add_theme_font_size_override("font_size", 26)
	aviso.add_theme_color_override("font_color", Color(1, 0.4, 0.35))
	v.add_child(aviso)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var cancelar := Button.new()
	cancelar.text = "Cancelar"
	var entrar := Button.new()
	entrar.text = "Entrar"
	for b: Button in [cancelar, entrar]:
		b.add_theme_font_size_override("font_size", 30)
		b.custom_minimum_size = Vector2(0, 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	var conferir := func(_t := "") -> void:
		if campo.text.sha256_text() == SENHA_SHA:
			liberado = true
			fundo.queue_free()
			abrir(j)
		else:
			aviso.text = "Senha errada."
			campo.clear()
	entrar.pressed.connect(conferir)
	campo.text_submitted.connect(conferir)
	cancelar.pressed.connect(fundo.queue_free)
	campo.grab_focus()

static func abrir(j: Node) -> void:
	var rows: Array = [
		{"t": "Personagem e classe", "cb": func(): personagens(j)},
		{"t": "Nível, diamantes e recursos", "cb": func(): nivel(j)},
		{"t": "Armas: refino +0 a +9", "cb": func(): refino(j)},
		{"t": "Combate: inimigos, imortal, recarga", "cb": func(): combate(j)},
		{"t": "Pet", "cb": func(): pet(j)},
		{"t": "Mundo: teleporte, noite, lua cheia", "cb": func(): mundo(j)},
		{"t": "Rodar testes automáticos (R001-R005)", "cb": func(): testes(j)},
		{"t": "Telemetria: mostrar / esconder", "cb": func(): telemetria(j)},
	]
	j._abrir("Desenvolvedor", "Atalhos para testar. Imortal: %s · Sem recarga: %s" % [_s(j.player.imortal), _s(j.combate != null and j.combate.sem_recarga)], rows)

static func _s(v: bool) -> String:
	return "LIGADO" if v else "desligado"

static func _voltar(j: Node) -> Dictionary:
	return {"t": "← Voltar", "cb": func(): abrir(j)}

# ---- personagem ----
static func personagens(j: Node) -> void:
	var rows: Array = [_voltar(j)]
	rows.append({"t": "Aldeão/aldeã (sem classe)", "cb": func(): j.heroi = ""; j.classe = ""; j._vestir_aldeao(); j._recalc(); j._save(); j.say("Agora: aldeão.", 2.0)})
	var l: Dictionary = Heroi.lista()
	for id: String in l:
		var info: Dictionary = l[id]
		var hid := id
		rows.append({"t": "%s · %s (%s)" % [CLASSE_NOME.get(info.classe, info.classe), info.nome, "M" if info.get("sexo", "m") == "m" else "F"],
			"off": j.heroi == id, "cb": func(): _vestir(j, hid)})
	j._abrir("Personagem e classe", "Troca na hora (as armas e a habilidade mudam junto).", rows)

static func _vestir(j: Node, id: String) -> void:
	if j.nivel_jog < j.NIVEL_CLASSE:
		j.nivel_jog = j.NIVEL_CLASSE
	j.vestir(id)
	j.say("Agora: %s %s." % [CLASSE_NOME.get(j.classe, ""), id], 2.0)
	personagens(j)

# ---- nível e recursos ----
static func nivel(j: Node) -> void:
	var rows: Array = [_voltar(j)]
	for n: int in [1, 5, 10, 20, 50, 75, 100]:
		var nn := n
		rows.append({"t": "Ir para o nível %d" % n, "off": j.nivel_jog == n, "cb": func(): _nivel(j, nn)})
	rows.append({"t": "+100 diamantes", "cb": func(): j.diamantes += 100; j._save(); nivel(j)})
	rows.append({"t": "+500 de madeira, pedra e comida", "cb": func():
		for k: String in ["madeira", "pedra", "comida"]:
			j.res[k] += 500
		j._save()
		nivel(j)})
	j._abrir("Nível e recursos", "Nível %d · ◆ %d · Madeira %d · Pedra %d · Comida %d" % [j.nivel_jog, j.diamantes, j.res.madeira, j.res.pedra, j.res.comida], rows)

static func _nivel(j: Node, n: int) -> void:
	j.nivel_jog = clampi(n, 1, Niveis.MAX)
	j.xp = 0
	j._recalc()
	j.player.hp = j.player.max_hp
	for e in j.enemies:
		if is_instance_valid(e) and e.has_method("ajustar_nivel"):
			e.ajustar_nivel(j.nivel_jog)
	j._save()
	nivel(j)

# ---- refino ----
static func refino(j: Node) -> void:
	var rows: Array = [_voltar(j)]
	for r: int in [0, 3, 4, 6, 7, 9]:
		var rr := r
		rows.append({"t": "Refino +%d na arma e na mão secundária%s" % [r, ["", "", "", "", "  (brilho suave)", "", "", "  (aura e faíscas)", "", "  (máximo)"][r]], "cb": func(): _refino(j, rr)})
	var cc = j.combate
	var txt := "Sem classe: escolha um personagem primeiro."
	if cc != null and cc.principal != null:
		txt = "Agora: arma +%d, mão secundária +%d. Escudo bloqueia %d%% de frente." % [cc.principal.data.refine_level, cc.secundaria.data.refine_level if cc.secundaria != null else 0, int(round((cc.secundaria.data.defense() if cc.has_shield_equipped() else 0.0) * 100))]
	j._abrir("Armas e refino", txt + "\nO refino vem do nível do item da loja (nível ÷ 10).", rows)

static func _refino(j: Node, r: int) -> void:
	var cl: String = j.classe_loja()
	if not j.LOJA.has(cl):
		return
	for cat: String in ["Armas", "Artefatos"]:
		var itens: Array = j.LOJA[cl].get(cat, [])
		if itens.is_empty():
			continue
		var id: String = itens[0][0]
		if not (id in j.compras):
			j.compras.append(id)
		j.equipado[cat] = id
		j.nivel_item[id] = r * 10 + (5 if r > 0 else 0)
	j._recalc()
	j._save()
	j.say("Refino +%d aplicado." % r, 2.0)
	refino(j)

# ---- combate ----
static func combate(j: Node) -> void:
	var rows: Array = [_voltar(j)]
	rows.append({"t": "Gerar 3 inimigos perto", "cb": func(): _inimigos(j, 3); j._fechar()})
	rows.append({"t": "Gerar 8 inimigos em volta (testar área)", "cb": func(): _inimigos(j, 8); j._fechar()})
	rows.append({"t": "Imortal: %s" % _s(j.player.imortal), "cb": func(): j.player.imortal = not j.player.imortal; combate(j)})
	rows.append({"t": "Sem recarga nas habilidades: %s" % _s(j.combate != null and j.combate.sem_recarga), "off": j.combate == null, "cb": func(): j.combate.sem_recarga = not j.combate.sem_recarga; combate(j)})
	rows.append({"t": "Zerar recarga agora", "off": j.combate == null, "cb": func():
		for i in j.combate._cd.size():
			j.combate._cd[i] = 0.0
		j.say("Recargas zeradas.", 1.5)
		combate(j)})
	rows.append({"t": "Vida e energia cheias", "cb": func(): j.player.hp = j.player.max_hp; j.player.energia = j.player.max_energia; combate(j)})
	rows.append({"t": "Derrotar inimigos a menos de 40 m", "cb": func():
		for e in j.enemies:
			if is_instance_valid(e) and not e._dead and e.global_position.distance_to(j.player.global_position) < 40.0:
				e.hurt(99999)
		j._fechar()})
	j._abrir("Combate", "Dano do golpe: %d · Vida %d/%d" % [j.player.damage, j.player.hp, j.player.max_hp], rows)

static func _inimigos(j: Node, n: int) -> void:
	var p: Vector3 = j.player.global_position
	var f: Vector3 = j.player.global_basis.z
	for i in n:
		var e := CharacterBody3D.new()
		e.set_script(preload("res://scripts/enemy.gd"))
		e.collision_mask = 3
		e.max_hp = 40 + j.nivel_jog * 2
		e.setup(j.ORC, j.player)
		var a := TAU * i / n
		var off: Vector3 = Vector3(cos(a), 0, sin(a)) * 5.0 if n > 3 else (f * 6.0 + j.player.global_basis.x * (i - 1) * 2.0)
		j.add_child(e)
		e.global_position = p + off
		j.enemies.append(e)
	j.say("%d inimigos gerados." % n, 2.0)

# ---- pet ----
static func pet(j: Node) -> void:
	var rows: Array = [_voltar(j)]
	rows.append({"t": "Ganhar o pet da classe agora", "off": j.pet_obtido or j.classe == "", "cb": func(): j.pet_obtido = true; j.pet_nivel = maxi(1, j.pet_nivel); j._pet_ajustar(); j._save(); pet(j)})
	for n: int in [1, 10, 20, 50, 100]:
		var nn := n
		rows.append({"t": "Pet no nível %d" % n, "off": not j.pet_obtido, "cb": func(): _pet_nivel(j, nn)})
	rows.append({"t": "Fusão: herói e pet no nível 100", "off": not j.pet_obtido, "cb": func(): _pet_nivel(j, 100); _nivel(j, Niveis.MAX); pet(j)})
	rows.append({"t": "Fusão sem missão (teste, %d s): %s" % [int(j.fusao.DURA_TESTE), _s(j.fusao.livre)], "cb": func(): j.fusao.livre = not j.fusao.livre; pet(j)})
	j._abrir("Pet", "Pet: %s · nível %d" % ["sim" if j.pet_obtido else "não", j.pet_nivel] + ("" if j.classe != "" else "\nEscolha uma classe primeiro (cada classe tem o seu pet)."), rows)

static func _pet_nivel(j: Node, n: int) -> void:
	j.pet_nivel = n
	j.pet_xp = 0
	j._pet_ajustar()
	if j.pet != null and is_instance_valid(j.pet):
		j.pet.nivel = n
		j.pet.aplicar_nivel()
	j._save()
	pet(j)

# ---- mundo ----
static func mundo(j: Node) -> void:
	var rows: Array = [_voltar(j)]
	rows.append({"t": "Ir para a Aldeia", "cb": func(): _ir(j, Vector3(0, 0, 8))})
	if j.mundo != null:
		for id: String in j.mundo.REGIOES:
			var info: Dictionary = j.mundo.REGIOES[id]
			if id == "orcs":
				continue   # a ilha é pelo barco
			var c: Vector3 = info.centro
			rows.append({"t": "Ir para: %s" % info.nome, "cb": func(): _ir(j, c * 0.85)})
		rows.append({"t": "Ir para o Cais", "cb": func(): _ir(j, j.mundo.CAIS_CASA + Vector3(-6, 0, 0))})
	rows.append({"t": "Dia (meio-dia)", "cb": func(): j.ceu.hora = 12.0; j._fechar()})
	rows.append({"t": "Noite", "cb": func(): j.ceu.hora = 22.0; j._fechar()})
	rows.append({"t": "Lua cheia agora (ataque dos lobisomens)", "cb": func(): j._fechar(); j._comecar_lua_cheia()})
	j._abrir("Mundo", "", rows)

static func _ir(j: Node, pos: Vector3) -> void:
	j._fechar()
	j.player.global_position = pos + Vector3(0, 0.5, 0)
	j.player.velocity = Vector3.ZERO
	j.say("Teleporte.", 1.5)

# ---- testes e telemetria ----
static func testes(j: Node) -> void:
	j._abrir("Testes automáticos", "Rodando R001 a R005…", [_voltar(j)])
	var s := CombatRegressionSuite.new()
	s.sair = false
	s.origem = Vector3(0, 400, 0)   # bem alto, longe da aldeia
	s.terminou.connect(func(linhas: Array, falhas: int):
		var txt := "\n".join(linhas.slice(1))
		j._abrir("Testes: %s" % ("TUDO OK" if falhas == 0 else "%d FALHARAM" % falhas), txt, [_voltar(j)]))
	j.add_child(s)

static func telemetria(j: Node) -> void:
	var t := j.get_node_or_null("/root/Telemetria")
	if t != null:
		t._painel.visible = not t._painel.visible
	j.say("Telemetria %s." % ("ligada" if t != null and t._painel.visible else "desligada"), 1.5)
