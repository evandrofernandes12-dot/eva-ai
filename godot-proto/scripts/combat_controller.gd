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
var _ao_errar: Callable          # golpe que não acertou nada pela hitbox: o jogo usa a checagem por distância

## Monta a partir do modelo do personagem (armas já presas por Heroi._prender).
func preparar(modelo: Node3D, a_classe: String, refino_main: int, refino_off: int) -> void:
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

## Postura de bloqueio: com escudo, liga o brilho defensivo e o bloqueio frontal.
func set_blocking(active: bool) -> void:
	var antes := blocking
	blocking = active and tem_escudo()
	if blocking != antes and tem_escudo():
		secundaria.brilho_defesa(blocking)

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

## Ponto de onde sai a flecha (arco) ou a magia (cajado): o MuzzlePoint da arma.
func ponto_disparo() -> Variant:
	var w := secundaria if classe == "arqueiro" else principal
	if w != null and is_instance_valid(w) and w.muzzle != null:
		return w.muzzle.global_position
	return null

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
		jogo.flash(alvo.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.6), 0.6, 0.2)
		Som.efeito("espada", alvo.global_position)
		if Som.eu != null:
			Som.eu.em_batalha()
