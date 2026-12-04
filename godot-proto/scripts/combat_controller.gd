extends Node
class_name CombatController
## Combate do jogador com armas modulares. Fica como filho do jogador e, a cada troca de personagem/arma:
## - cria (ou reaproveita) os dois BoneAttachment3D das mãos: main_hand_mount (hand_r) e off_hand_mount (hand_l);
## - liga uma WeaponInstance ao modelo de cada arma (espada, lança, cajado / escudo, arco, orbe ou chama);
## - expõe os métodos que a animação chama (Call Method Track): anim_enable_hitbox, anim_disable_hitbox,
##   anim_fire_projectile e anim_finish_attack. Como as animações vêm da biblioteca compartilhada (usada também
##   pelos aldeões e guardas), em vez de mexer nelas os mesmos métodos são chamados nos tempos de cada golpe.

const HIT_LIGA := 0.12          # s depois do início do golpe: liga a hitbox
const HIT_DESLIGA := 0.42       # desliga
const GOLPE_FIM := 0.5

var jogo: Node
var dono: Node3D
var classe := ""
var main_hand_mount: BoneAttachment3D
var off_hand_mount: BoneAttachment3D
var principal: WeaponInstance
var secundaria: WeaponInstance
var _alvo_tiro: Node3D
var blocking := false            # postura de bloqueio com escudo (set_blocking)
const BLOQUEIO_ESCUDO := 0.65    # escudo bloqueia 65% do dano de frente (+10% por refino, até 92%)
const ANGULO_FRENTE := 70.0      # graus para cada lado contados como "de frente"
var _no_golpe := false
var _ao_errar: Callable
var skills: Array = []           # SkillData por slot (slot 0 = habilidade da classe)
var _cd: Array = []              # cooldown restante por slot
var _skill_pendente: SkillData   # disparada no anim_trigger_skill (impacto/conjuração)
var _buff_mult := 1.0
var sem_recarga := false         # área de desenvolvedor: habilidades sem recarga            # dano extra dos projéteis enquanto a arma está encantada          # golpe que não acertou nada pela hitbox: o jogo usa a checagem por distância

## Monta a partir do modelo do personagem (armas já presas por Heroi._prender).
func preparar(modelo: Node3D, a_classe: String, refino_main: int, refino_off: int) -> void:
	if a_classe != classe or skills.is_empty():   # habilidades da classe (cooldown zera ao trocar de classe)
		var sk0 := SkillData.da_classe(a_classe)
		skills = [sk0] if sk0 != null else []
		var sk1 := SkillData.segunda_da_classe(a_classe)
		if sk1 != null:
			skills.append(sk1)
		_cd = []
		for i in skills.size():
			_cd.append(0.0)
	classe = a_classe
	principal = null
	secundaria = null
	var sk := Fit.find_node_of(modelo, "Skeleton3D") as Skeleton3D
	if sk == null:
		return
	main_hand_mount = null
	off_hand_mount = null
	for ba: BoneAttachment3D in sk.find_children("*", "BoneAttachment3D", false, false):
		var osso := String(ba.bone_name).to_lower()
		if osso == "hand_r" and main_hand_mount == null and ba.get_child_count() > 0:
			main_hand_mount = ba
		elif (osso == "hand_l" or osso == "lowerarm_l") and off_hand_mount == null and ba.get_child_count() > 0:
			off_hand_mount = ba
	if main_hand_mount == null:
		main_hand_mount = _montagem(sk, "hand_r", "MainHandMount")
	if off_hand_mount == null:
		off_hand_mount = _montagem(sk, "hand_l", "OffHandMount")
	var cor: Color = {"guerreiro": Color(1.0, 0.85, 0.45), "lanceiro": Color(0.55, 0.85, 1.0), "arqueiro": Color(0.6, 1.0, 0.55), "mago": Color(1.0, 0.45, 0.15)}.get(classe, Color(1, 1, 1))
	# mão principal: modelo da espada/lança/cajado dentro do pivô do encaixe
	var m_main := _modelo_em(main_hand_mount)
	if m_main != null:
		var d := WeaponData.new()
		d.weapon_name = m_main.scene_file_path.get_file().get_basename() if m_main.scene_file_path != "" else String(m_main.name)
		d.slot = WeaponData.Slot.MAIN_HAND
		d.attack_type = WeaponData.AttackType.RANGED if classe == "mago" else WeaponData.AttackType.MELEE
		d.base_damage = float(dono.get("damage"))
		d.refine_level = refino_main
		d.custom_glow_color = cor
		principal = _instancia(m_main, d)
		var ponta := m_main.get_parent().get_node_or_null("Ponta") as Marker3D   # cajado: a ponta já ajustada em hero.gd
		if ponta != null:
			principal.muzzle.global_position = ponta.global_position
	# mão secundária: escudo (encaixe no antebraço), arco (IK) ou orbe/chama (flutuando)
	var arco := sk.find_child("ArcoIK", false, false)
	var magia := sk.find_child("MaoMagia", false, false)
	var m_off: Node3D = null
	var tipo := WeaponData.AttackType.SHIELD
	if arco != null and arco.get("arco") != null:
		m_off = arco.arco
		tipo = WeaponData.AttackType.RANGED
	elif magia != null and magia.get("efeito") != null:
		m_off = magia.efeito
		tipo = WeaponData.AttackType.RANGED
	else:
		m_off = _modelo_em(off_hand_mount)
	if m_off != null:
		var d2 := WeaponData.new()
		d2.weapon_name = m_off.scene_file_path.get_file().get_basename() if m_off.scene_file_path != "" else String(m_off.name)
		d2.slot = WeaponData.Slot.OFF_HAND
		d2.attack_type = tipo
		d2.defense_bonus = BLOQUEIO_ESCUDO if tipo == WeaponData.AttackType.SHIELD else 0.6
		d2.refine_level = refino_off
		d2.custom_glow_color = cor
		secundaria = _instancia(m_off, d2)
		if arco != null and m_off == arco.get("arco"):
			secundaria.muzzle.position = Vector3.ZERO   # flecha sai do meio do arco (na corda), não da ponta
		secundaria.floating_bob = magia != null and not bool(magia.get("chama"))
	blocking = false
	if dono != null and dono.get("em_guarda") == true:
		set_blocking(true)

func _montagem(sk: Skeleton3D, osso: String, nome: String) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.name = nome
	ba.bone_name = osso if sk.find_bone(osso) >= 0 else osso.capitalize()
	sk.add_child(ba)
	return ba

## Primeiro modelo 3D dentro do encaixe (BoneAttachment > pivô > modelo).
func _modelo_em(ba: BoneAttachment3D) -> Node3D:
	if ba == null or ba.get_child_count() == 0:
		return null
	var piv := ba.get_child(0) as Node3D
	if piv == null:
		return null
	for c in piv.get_children():
		if c is Node3D and not (c is Marker3D) and not (c is WeaponInstance):
			return c
	return null

func _instancia(modelo: Node3D, d: WeaponData) -> WeaponInstance:
	for velho in modelo.find_children("*", "WeaponInstance", false, false):
		velho.free()
	var w := WeaponInstance.new()
	w.name = "WeaponInstance"
	modelo.add_child(w)
	w.configurar(d, dono)
	w.acertou.connect(_acertou)
	return w

## Tem escudo (item SHIELD) na mão secundária?
func tem_escudo() -> bool:
	return secundaria != null and is_instance_valid(secundaria) and secundaria.data != null and secundaria.data.attack_type == WeaponData.AttackType.SHIELD

## Postura de bloqueio: com escudo, liga o brilho defensivo e o bloqueio frontal (o jogador também entra
## em guarda: anda devagar e o player.gd passa a reduzir o dano de frente).
func set_blocking(active: bool) -> void:
	if dono != null and dono.get("defendendo") != null and bool(dono.defendendo) != active:
		dono.defendendo = active
	var antes := blocking
	blocking = active and tem_escudo()
	if blocking != antes and tem_escudo():
		secundaria.brilho_defesa(blocking)
	if not tem_escudo():
		_defesa_classe(active)

## Defesa sem escudo, por classe: mago bate o cajado e ergue a redoma; arqueiro segura o arco com as
## duas mãos à frente (arco_ik.gd). Os dois continuam com 75% de redução (player.hurt_de).
const REDOMA := preload("res://scripts/redoma.gd")
const HAB2 := preload("res://scripts/habilidades2.gd")
var _redoma: Node3D

func tem_defesa() -> bool:
	return tem_escudo() or classe in ["mago", "arqueiro"]

func _defesa_classe(active: bool) -> void:
	if dono == null:
		return
	dono.set("sem_bolha", classe in ["mago", "arqueiro"])
	if classe == "arqueiro":
		var ik := _arco_ik()
		if ik != null:
			ik.set("defesa", active)
	elif classe == "mago":
		if active and (_redoma == null or not is_instance_valid(_redoma)):
			_redoma = REDOMA.new()
			dono.add_child(_redoma)
			var m: Variant = dono.get("model")
			if m is Node3D:   # o corpo desce um pouco junto com o cajado batendo no chão
				var y0: float = (m as Node3D).position.y
				var tw := (m as Node3D).create_tween()
				tw.tween_property(m, "position:y", y0 - 0.1, 0.1).set_ease(Tween.EASE_OUT)
				tw.tween_property(m, "position:y", y0, 0.25).set_ease(Tween.EASE_OUT)
		elif not active and _redoma != null and is_instance_valid(_redoma):
			_redoma.fechar()
			_redoma = null

## O jogador segurou um golpe em defesa (player.hurt_de).
func defesa_segurou() -> void:
	if _redoma != null and is_instance_valid(_redoma):
		_redoma.pulso()

## O golpe veio da frente do personagem? (origem desconhecida conta como de frente)
func de_frente(origem) -> bool:
	if origem == null or dono == null:
		return true
	var v: Vector3 = (origem as Vector3) - dono.global_position
	v.y = 0.0
	if v.length() < 0.05:
		return true
	var f := dono.global_basis.z
	f.y = 0.0
	return f.normalized().dot(v.normalized()) >= cos(deg_to_rad(ANGULO_FRENTE))

## Dano que passa pelo escudo em guarda (65% bloqueado, mais com refino).
func dano_em_guarda(dano: int) -> int:
	var bloq := BLOQUEIO_ESCUDO
	if tem_escudo():
		bloq = secundaria.data.defense()
	return maxi(1, int(round(dano * (1.0 - bloq))))

## Golpe corpo a corpo: a hitbox fica ligada numa janela do golpe; se ninguém for atingido por ela,
## `ao_errar` faz a checagem por distância (garante o acerto em toque rápido no celular).
func golpe_melee(ao_errar: Callable) -> void:
	if principal == null or principal.hitbox == null:
		ao_errar.call()
		return
	_ao_errar = ao_errar
	_no_golpe = true
	var t := dono.get_tree()
	t.create_timer(HIT_LIGA).timeout.connect(anim_enable_hitbox)
	t.create_timer(HIT_DESLIGA).timeout.connect(anim_disable_hitbox)
	t.create_timer(GOLPE_FIM).timeout.connect(anim_finish_attack)

## Rastro da lâmina durante o golpe todo.
const RASTRO_FIM := 0.46
func rastro_golpe() -> void:
	if principal == null or not is_instance_valid(principal) or principal.trail == null:
		return
	principal.rastro(true)
	var w := principal
	dono.get_tree().create_timer(RASTRO_FIM).timeout.connect(func():
		if is_instance_valid(w):
			w.rastro(false))

## Ponto de onde sai a flecha (arco) ou a magia (cajado): o MuzzlePoint da arma.
func ponto_disparo() -> Variant:
	var w := secundaria if classe == "arqueiro" else principal
	if w != null and is_instance_valid(w) and w.muzzle != null:
		return w.muzzle.global_position
	return null

# ---- habilidades ----
func _process(delta: float) -> void:
	for i in _cd.size():
		_cd[i] = maxf(0.0, float(_cd[i]) - delta)

func skill(slot: int) -> SkillData:
	return skills[slot] if slot >= 0 and slot < skills.size() else null

## Segundos que faltam para poder usar de novo (0 = pronta).
func cooldown_restante(slot: int) -> float:
	return float(_cd[slot]) if slot >= 0 and slot < _cd.size() else 0.0

## Usa a habilidade do slot. Devolve a recarga (s) se foi usada, ou 0.0 se não existe / ainda recarrega.
func use_skill(slot_index: int) -> float:
	var s := skill(slot_index)
	if s == null or cooldown_restante(slot_index) > 0.0 or dono.get("_dead") == true:
		return 0.0
	_cd[slot_index] = 0.0 if sem_recarga else s.cooldown
	_skill_pendente = s
	if s.skill_type != SkillData.SkillType.WEAPON_BUFF and jogo != null and jogo.has_method("virar_para_inimigo"):
		jogo.virar_para_inimigo(maxf(8.0, s.area_radius * 3.0))
	if dono.has_method("tocar_skill"):
		dono.tocar_skill(s.animation_name, s.trigger_delay + 0.35)
	if classe == "arqueiro":
		var ik := _arco_ik()
		if ik != null:   # Chuva de Flechas: mira para o céu
			ik.disparar(MIRA_CHUVA if s.skill_type == SkillData.SkillType.ARROW_RAIN else 0.0)
	# a biblioteca de animações é compartilhada: o "frame do impacto" é o trigger_delay da habilidade
	dono.get_tree().create_timer(s.trigger_delay).timeout.connect(anim_trigger_skill)
	return 0.01 if sem_recarga else s.cooldown

## Ataque básico (botão ATACAR do CombatHUD): o mesmo golpe do jogador (player.attack -> main._on_player_attack).
func trigger_attack() -> void:
	if dono != null and dono.has_method("attack"):
		dono.attack()

## Tem escudo na mão secundária? (o botão ESCUDO só aparece nesse caso)
func has_shield_equipped() -> bool:
	return tem_escudo()

## Efeito da habilidade no instante do impacto no chão / conjuração (Call Method Track da animação).
func anim_trigger_skill() -> void:
	var s := _skill_pendente
	_skill_pendente = null
	if s == null or not is_instance_valid(dono) or dono.get("_dead") == true:
		return
	var dano := int(round(float(dono.get("damage")) * s.damage_multiplier))
	match s.skill_type:
		SkillData.SkillType.WEAPON_BUFF:
			var w := secundaria if classe == "arqueiro" else principal
			if w != null and is_instance_valid(w):
				w.apply_weapon_buff(s.duration, s.buff_color, s.override_projectile)
				w.set_meta("explosao", s.explosion_radius)
				_buff_mult = s.damage_multiplier
			Som.efeito("fogo", dono.global_position)
			if classe == "arqueiro":
				_flecha_mae(s, dano)
		SkillData.SkillType.GROUND_AOE:
			_zona(s, dano, _ponto_conjuracao(s), "circulo")
			Som.efeito("magia", dono.global_position)
		SkillData.SkillType.RADIAL_SLAM:
			var f := dono.global_basis.z
			f.y = 0.0
			f = f.normalized()
			var c := dono.global_position
			if s.forward_offset > 0.0:   # guerreiro: meia-lua sai do herói e corre forward_offset metros
				var z := _zona(s, dano, c, "corte")
				z.alcance = s.forward_offset
				z.look_at(c + f, Vector3.UP)
				Som.efeito("espada", c)
				Som.efeito("corte", c)
			else:   # lanceiro: terremoto onde a lança bate
				c += f * 0.8
				_zona(s, dano, c, "onda")
				Som.efeito("pedra", c)
				Som.efeito("trovao", c, -6.0)
		_:   # 2ª habilidade (Salto Esmagador, Chuva de Lanças, Chuva de Flechas, Meteoro)
			HAB2.usar(self, s, dano)

# ---------- arqueiro: uma flecha de fogo sai do arco e se divide em várias flechas grandes ----------
const MIRA_CHUVA := 70.0          # graus para cima: o arqueiro atira a flecha da Chuva de Flechas para o céu
const DIVIDE_EM := 6              # flechas grandes depois da divisão
const DIVIDE_DIST := 7.0          # m que a flecha-mãe voa antes de se dividir
const DIVIDE_TEMPO := 0.3         # s até a divisão
const LEQUE := 70.0               # graus de abertura do leque (total)
const ALCANCE_FLECHAS := 38.0     # m: inimigos que as flechas procuram

func _arco_ik() -> Node:
	var m: Variant = dono.get("model")
	return (m as Node).find_child("ArcoIK", true, false) if m is Node else null

func _frente() -> Vector3:
	var f := dono.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.BACK

func _flecha_mae(s: SkillData, dano: int) -> void:
	if jogo == null:
		return
	var f := _frente()
	var de := dono.global_position + Vector3(0, 1.35, 0) + f * 0.6
	var pd: Variant = ponto_disparo()
	if pd != null:
		de = pd
	var mae := Node3D.new()
	if jogo.has_method("_flecha"):
		var v: Node3D = jogo._flecha()
		v.scale = Vector3.ONE * 1.6
		mae.add_child(v)
	var bola := Vfx.bola_luz(2.2, Color(1.0, 0.55, 0.15))
	bola.position = Vector3(0, 0, -0.7)
	mae.add_child(bola)
	var ch := Vfx.chamas(Vector3(0.1, 0.1, 0.5), 0.45, 120, s.buff_color)
	ch.position = Vector3(0, 0, -0.3)
	mae.add_child(ch)
	jogo.add_child(mae)
	var fim := de + f * DIVIDE_DIST + Vector3.UP * 1.3
	mae.global_position = de
	mae.look_at(fim, Vector3.UP)
	jogo.flash(de, s.buff_color, 1.2, 0.2)
	var tw := mae.create_tween()
	tw.tween_property(mae, "global_position", fim, DIVIDE_TEMPO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_dividir.bind(mae, s, dano, f))

func _dividir(mae: Node3D, s: SkillData, dano: int, f: Vector3) -> void:
	var pos := mae.global_position
	mae.queue_free()
	if not is_instance_valid(dono):
		return
	jogo.flash(pos, Color(1.0, 0.6, 0.2), 4.5, 0.4)
	Vfx.faiscas(jogo, pos, Color(1.0, 0.65, 0.25), 70, 2.8)
	Vfx.explosao_fogo(jogo, pos, 1.6)
	Som.efeito("fogo", pos)
	CameraShake3D.shake(dono.get_tree(), 0.3, pos, 40.0)
	# alvos: os inimigos vivos mais perto (repete se houver menos que DIVIDE_EM)
	var vivos: Array = []
	var lista: Array = jogo.get("enemies") if jogo.get("enemies") != null else []
	for e in lista:
		if is_instance_valid(e) and e.get("_dead") != true and (e as Node3D).global_position.distance_to(pos) < ALCANCE_FLECHAS:
			vivos.append(e)
	vivos.sort_custom(func(a, b): return (a as Node3D).global_position.distance_squared_to(pos) < (b as Node3D).global_position.distance_squared_to(pos))
	for i in DIVIDE_EM:
		var ang := deg_to_rad(lerpf(-LEQUE * 0.5, LEQUE * 0.5, float(i) / float(DIVIDE_EM - 1)))
		var dir := f.rotated(Vector3.UP, ang) + Vector3.UP * 0.25
		var alvo: Node3D = vivos[i % vivos.size()] if not vivos.is_empty() else null
		var vis: Node3D = jogo._flecha() if jogo.has_method("_flecha") else null
		if vis != null:
			vis.scale = Vector3.ONE * 2.6
		var cfg := {"atirador": dono, "alvos": lista, "jogo": jogo, "area_dano": s.explosion_radius, "cor": s.buff_color,
			"fogo": true, "escala": 2.6, "guia": 7.0, "guia_depois": 0.12, "velocidade": 30.0, "gravidade": 1.5}
		var p := Projectile3D.lancar(jogo, pos, alvo, Projectile3D.Modo.ARROW, dano, vis, cfg)
		p._vel = dir.normalized() * p.velocidade   # abre em leque; depois curva até o alvo
		p._alinhar()

## Mago: no inimigo mais perto (até 14 m); sem inimigo, 6 m à frente.
func _ponto_conjuracao(s: SkillData) -> Vector3:
	var p := dono.global_position
	var best := 14.0
	var alvo: Node3D = null
	if jogo != null:
		for e in jogo.enemies:
			if is_instance_valid(e) and not e._dead and e.global_position.distance_to(p) < best:
				best = e.global_position.distance_to(p)
				alvo = e
	if alvo != null:
		return Vector3(alvo.global_position.x, p.y, alvo.global_position.z)
	var f := dono.global_basis.z
	f.y = 0.0
	return p + f.normalized() * (6.0 if s.forward_offset == 0.0 else s.forward_offset)

func _zona(s: SkillData, dano: int, centro: Vector3, estilo: String) -> AoEZone3D:
	var z := AoEZone3D.new()
	z.conjurador = dono
	z.alvos = jogo.enemies if jogo != null else []
	z.dano = dano
	z.raio = s.area_radius
	z.duracao = s.duration if s.skill_type == SkillData.SkillType.GROUND_AOE else 0.0
	z.tick = s.tick_interval
	z.cor = s.buff_color
	z.estilo = estilo
	z.tremor = s.camera_trauma
	if s.spawn_scene != null:
		z.visual = s.spawn_scene.instantiate() as Node3D
	if estilo == "corte":
		z.alcance = s.forward_offset
	var pai: Node3D = jogo if jogo != null else dono.get_parent()
	z.position = pai.global_transform.affine_inverse() * centro   # antes de entrar na árvore: o visual nasce no lugar certo
	pai.add_child(z)
	z.global_position = centro
	return z

## Projétil encantado (arco em chamas): devolve as mudanças para o próximo tiro, ou {} sem encanto.
func buff_projetil() -> Dictionary:
	var w := secundaria if classe == "arqueiro" else principal
	if w == null or not is_instance_valid(w) or not w.buff_ativo():
		return {}
	return {"cor": w.buff_cor, "area_dano": float(w.get_meta("explosao", 2.5)), "fogo": true, "mult": _buff_mult, "cena": w.buff_projetil}

# ---- métodos chamados pela animação (Call Method Track) ----
func anim_enable_hitbox() -> void:
	if principal != null and is_instance_valid(principal):
		principal.ligar_hitbox()

func anim_disable_hitbox() -> void:
	if principal != null and is_instance_valid(principal):
		principal.desligar_hitbox()

## Dispara o projétil (flecha ou magia) na direção do alvo; sem alvo, para onde a câmera olha.
func anim_fire_projectile() -> void:
	if jogo != null and jogo.has_method("disparar_projetil"):
		jogo.disparar_projetil(_alvo_tiro)

func anim_finish_attack() -> void:
	if not _no_golpe:
		return
	_no_golpe = false
	anim_disable_hitbox()
	if principal != null and is_instance_valid(principal) and principal.acertos() == 0 and _ao_errar.is_valid():
		_ao_errar.call()

func _acertou(alvo: Node, hb: Hurtbox3D) -> void:
	if jogo != null and not (alvo in jogo.enemies):   # só inimigos (aldeões, guardas e animais não)
		return
	if hb != null:
		hb.receber(int(dono.get("damage")), dono.global_position, true)   # flash, empurrão e hitstop
	else:
		alvo.hurt(int(dono.get("damage")))
	if jogo != null:
		var pt: Vector3 = alvo.global_position + Vector3(0, 1.0, 0)
		jogo.flash(pt, Color(1.0, 0.85, 0.55), 0.7, 0.18)
		Vfx.faiscas(jogo, pt, Color(1.0, 0.7, 0.3), 18, 1.0)
		Som.efeito("espada", alvo.global_position)
		if Som.eu != null:
			Som.eu.em_batalha()
