extends Node
## FUSÃO do herói com o pet lendário (os dois no nível 100), durante uma caçada do Rei.
## O pet voa para dentro do herói numa espiral de luz e vira armadura (scripts/armaduras.gd):
## lanceiro + urso = prata com capacete; arqueiro + lobo = negra com elmo fino (tiara) de lobo;
## guerreiro + cavalo alado = branca e dourada com asas; mago + fênix = de fogo com asas e elmo fino (tiara) de fênix.
## Fundidos, os golpes ficam FORCA vezes mais fortes (main._recalc). Dura até a fera da caçada cair
## (ou DURA_TESTE segundos no teste da área DEV, sem missão). O botão FUNDIR fica em botoes_acao.gd.

const FORCA := 10              # multiplicador de dano enquanto fundidos
const DURA_TESTE := 60.0       # segundos de fusão no teste sem missão (MENU > DEV > Pet)
const VOO := 0.75              # segundos do pet voando para dentro do herói
const ARM := preload("res://scripts/armaduras.gd")
const COMPLETA := preload("res://scripts/armadura_completa.gd")   # armaduras do documento (peças geométricas nos ossos)
const NOME := {"cavalo": "cavalo alado", "urso": "urso", "lobo": "lobo", "fenix": "fênix"}

var j: Node                    # main.gd
var ativa := false
var livre := false             # área DEV: pode fundir sem caçada do Rei
var resta := -1.0              # segundos que faltam (< 0: até a fera cair)
var _transf := false
var _t := 0.0
var _modelo: Node3D
var _asas: Array = []
var _pecas: Array = []
var _capa: MeshInstance3D = null   # capa do guerreiro: levanta com a velocidade
var _golpe := 0.0              # 0..1: as asas abrem no golpe do guerreiro
var _ap: AnimationPlayer = null
var _anim_atk := ""
var _escudo: MeshInstance3D = null   # escudo redondo do urso: gira para a cabeça ficar sempre em pé
var _escudo_base := Basis()
var _cajado: Node = null       # cajado_ik.gd do mago (modelo do Blender)
var _pos_ponta := {}           # Marker3D da ponta do cajado da classe -> posição de antes
var _mats := {}                # MeshInstance3D -> material_override de antes
var _aura: Array = []
var _vis := {}                 # Node3D -> visible de antes (armadura de malha esconde o corpo e as armas da classe)

## Armaduras feitas a partir da arte (models/fusao/, gerador em tools/fusao/): peças rígidas presas nos ossos
## do herói (o corpo e as animações continuam os dele), a roupa escurece e o arco da arte substitui o da classe.
const PECAS := {}   # classe -> peças da arte (models/fusao/), ex.: {"arqueiro": "lobo"}; vazio = armadura de peças geométricas
const PECA_OSSO := {"capacete": "Head", "manto": "spine_03"}
const ESCONDER := ["Eyes", "Eyebrows", "Capuz", "Capuz_Borda", "Ombreira_l", "Ombreira_r", "Couraca", "Tira_X", "Tira_X_001", "Tunica",
	"Calca", "Botas", "Joelheira_l", "Joelheira_r", "Saiote", "Tabardo", "Tabardo_Faixa", "Cinto", "Capa", "Capa_Borda"]   # pernas e quadril: malha da arte com pele (models/fusao/*_pernas.res)
const ENCHE_TAM := Vector3(0.3, 0.42, 0.2)    # tamanho do enchimento do peito (m, espaço do esqueleto)
const ENCHE_POS := Vector3(0, 0.06, 0.0)      # posição em relação ao osso spine_03
const ESCURO := Color(0.2, 0.2, 0.24)   # quanto a roupa escurece na fusão com peças
var _sup := {}                 # MeshInstance3D -> materiais de superfície de antes

## Personagem completo feito no Blender (scripts/personagens/lobo_negro/ na raiz do repositório): mesmo esqueleto dos
## heróis, então entra no Skeleton3D dele e usa as mesmas animações. Partes: Lobo_Corpo, Lobo_Pelo, Lobo_Olhos e Arco_Lobo.
## Mago (scripts/personagens/mago_fenix/): Mago_Corpo, Mago_Penas, Asa_l/Asa_r (forma "bater") e Cajado_Fenix.
## Guerreiro (scripts/personagens/guerreiro_cavalo/): Cavalo_Corpo, Cavalo_Penas, Cavalo_Capa (forma "voar"), Asa_l/Asa_r,
## Espada_Alada e Escudo_Alado (entram nos encaixes da classe). O elmo é aberto: aparece o rosto do próprio herói.
## Lanceiro (scripts/personagens/lanceiro_urso/): Urso_Corpo, Urso_Pelo, Urso_Olhos, Lanca_Gelo e Escudo_Urso.
const ROSTO := ["guerreiro", "lanceiro", "arqueiro", "mago"]   # classes em que aparece o rosto do próprio herói
const TIARA := ["arqueiro", "mago"]   # elmo fino, só um arco na testa: o cabelo também aparece
const CABELO_RESERVA := "res://models/herois/A2.gltf"   # quem só tinha capuz (careca por baixo) ganha este cabelo
const COM_ARMAS := ["guerreiro", "lanceiro"]   # a arma e o escudo do modelo entram nos encaixes da classe
const FOLGA_ESCUDO := Vector3(0.03, 0, 0)       # a armadura é fina: o escudo encosta mais no braço
const VEL_CAPA := 6.0          # velocidade (m/s) em que a capa voa por inteiro
const CAJADO_IK := preload("res://scripts/cajado_ik.gd")
const FOGO_CAJADO := Vector3(0, 0.8, 0)   # chama dentro do cajado, a partir do punho
const MODELOS := {"arqueiro": "res://models/fusao/lobo_negro.glb", "mago": "res://models/fusao/mago_fenix.glb",
	"guerreiro": "res://models/fusao/guerreiro_cavalo.glb", "lanceiro": "res://models/fusao/lanceiro_urso.glb"}   # classe sem modelo aqui: armadura_completa.gd

## Cor da luz da fusão por classe.
const AURA := {"lanceiro": Color(0.75, 0.85, 1.0), "arqueiro": Color(0.72, 0.76, 1.0), "guerreiro": Color(1.0, 0.82, 0.35), "mago": Color(1.0, 0.45, 0.1)}

func cor() -> Color:
	return AURA.get(j.classe, Color(1.0, 0.82, 0.35))

static func fera_viva(jogo: Node) -> bool:
	var f = jogo._fera
	return f != null and is_instance_valid(f) and not f._dead

## Herói e pet lendários (o botão aparece numa caçada, ou sempre no teste DEV).
func lendarios() -> bool:
	return j.classe != "" and j.pet_obtido and j.pet_nivel >= 100 and j.nivel_jog >= 100

func mostrar_botao() -> bool:
	return ativa or (lendarios() and (livre or fera_viva(j)))

## "" se pode fundir agora; senão, o motivo.
func motivo() -> String:
	if j.classe == "" or not j.pet_obtido:
		return "Você ainda não tem um pet."
	if j.pet_nivel < 100:
		return "Seu pet precisa chegar ao nível 100 (lendário)."
	if j.nivel_jog < 100:
		return "Você precisa chegar ao nível 100 (lendário)."
	if not livre and not fera_viva(j):
		return "A fusão só acontece numa caçada do Rei, enquanto a fera estiver viva."
	if j.pet == null or not is_instance_valid(j.pet):
		return "Seu pet não está por perto."
	return ""

## Botão FUNDIR: funde; já fundido, separa.
func botao() -> void:
	if _transf:
		return
	if ativa:
		separar("Vocês se separaram.")
		return
	var m := motivo()
	if m != "":
		j.say(m, 3.5)
		return
	fundir()

func fundir() -> void:
	if j.montaria != null:
		j.montaria.desmontar()
	_transf = true
	var p: Node3D = j.player
	var pet: Node3D = j.pet
	var c := cor()
	var alvo := p.global_position + Vector3(0, 1.2, 0)
	pet.set_process(false)
	var esc0 := pet.scale   # tamanho do pet pelo nível (volta igual depois)
	var tw := pet.create_tween()   # o pet voa para dentro do herói, encolhendo
	tw.tween_property(pet, "global_position", alvo, VOO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(pet, "scale", Vector3.ONE * 0.15, VOO)
	var orb := Vfx.orbes(0.9, c, 48)   # espiral de luz subindo em volta do herói
	p.add_child(orb)
	orb.position.y = 0.1
	orb.emitting = true
	get_tree().create_timer(2.5).timeout.connect(orb.queue_free)
	Vfx.brilho(j, alvo, c, 1.4, VOO)
	Som.efeito("magia", alvo)
	await get_tree().create_timer(VOO).timeout
	if not is_instance_valid(p):
		_transf = false
		return
	if is_instance_valid(pet):
		pet.visible = false
		pet.scale = esc0
	_vestir()
	alvo = p.global_position + Vector3(0, 1.2, 0)
	Vfx.brilho(j, alvo, c.lerp(Color.WHITE, 0.4), 3.2, 0.55)
	Vfx.faiscas(j, alvo, c, 48, 2.2)
	if j.classe == "mago":
		Vfx.explosao_fogo(j, p.global_position + Vector3(0, 0.5, 0), 2.5)
	CameraShake3D.shake(get_tree(), 0.6, alvo, 60.0)
	Som.efeito("trovao", alvo, -6.0)
	ativa = true
	_transf = false
	resta = -1.0 if fera_viva(j) else DURA_TESTE
	j._recalc()
	j.say("FUSÃO LENDÁRIA! Você e seu %s agora são um só: golpes %dx mais fortes!" % [NOME.get(j._pet_tipo, "pet"), FORCA], 5.0)

func separar(msg := "") -> void:
	if not ativa:
		return
	ativa = false
	_desvestir()
	var p: Node3D = j.player
	var pet: Node3D = j.pet
	var pos := p.global_position + Vector3(0, 1.0, 0)
	if pet != null and is_instance_valid(pet):
		pet.visible = true
		pet.set_process(true)
		pet.global_position = p.global_position + p.global_transform.basis.x * 1.6 + Vector3(0, 3.0 if j._pet_tipo == "fenix" else 0.0, 0)
	Vfx.brilho(j, pos, cor(), 2.0, 0.4)
	Vfx.faiscas(j, pos, cor(), 24, 1.4)
	j._recalc()
	if msg != "":
		j.say(msg, 4.0)

func _vestir() -> void:
	_modelo = j.player.model
	var sk := Fit.find_node_of(_modelo, "Skeleton3D") as Skeleton3D
	if sk == null:
		return
	_mats.clear()
	_vis.clear()
	_sup.clear()
	if MODELOS.has(j.classe) and ResourceLoader.exists(MODELOS[j.classe]):
		_vestir_modelo(sk, MODELOS[j.classe])
	elif PECAS.has(j.classe):
		var nome: String = PECAS[j.classe]
		for ch in sk.get_children():
			if not ch is MeshInstance3D:
				continue
			var mi0 := ch as MeshInstance3D
			if ESCONDER.has(String(mi0.name)):   # rosto, capuz e ombreiras ficam por baixo do capacete e do manto
				_vis[mi0] = mi0.visible
				mi0.visible = false
				continue
			var antes := []
			for i in mi0.get_surface_override_material_count():   # o resto da roupa escurece (armadura negra), sem perder o desenho
				antes.append(mi0.get_surface_override_material(i))
				var base := mi0.get_active_material(i)
				if base is StandardMaterial3D:
					var md := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
					md.albedo_color = md.albedo_color * ESCURO
					md.metallic = maxf(md.metallic, 0.45)
					md.roughness = minf(md.roughness, 0.55)
					mi0.set_surface_override_material(i, md)
			_sup[mi0] = antes
		for peca: String in PECA_OSSO:   # capacete de lobo na cabeça, manto de pelo e peitoral no peito
			var ba := BoneAttachment3D.new()
			ba.bone_name = PECA_OSSO[peca]
			sk.add_child(ba)
			var pm := MeshInstance3D.new()
			pm.mesh = load("res://models/fusao/%s_%s.res" % [nome, peca])
			ba.add_child(pm)
			_pecas.append(ba)
		var io := sk.find_bone("spine_03")
		if io >= 0:   # enchimento escuro dentro do manto: o corpo do herói não tem peito por baixo da roupa (senão fica um buraco)
			var bf := BoneAttachment3D.new()
			bf.bone_name = "spine_03"
			sk.add_child(bf)
			var fm := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.5
			es.height = 1.0
			var me := StandardMaterial3D.new()
			me.albedo_color = Color(0.07, 0.07, 0.09)
			me.metallic = 0.5
			me.roughness = 0.5
			es.material = me
			fm.mesh = es
			var po := sk.get_bone_global_pose(io)
			var alvo := Transform3D(Basis.from_scale(ENCHE_TAM), po.origin + ENCHE_POS)
			fm.transform = po.affine_inverse() * alvo
			bf.add_child(fm)
			_pecas.append(bf)
		if ResourceLoader.exists("res://models/fusao/%s_pernas.res" % nome):   # pernas, botas, saia e rabo de pelo: seguem os ossos
			var mp := MeshInstance3D.new()
			mp.mesh = load("res://models/fusao/%s_pernas.res" % nome)
			mp.skin = load("res://models/fusao/%s_pernas_skin.tres" % nome)
			sk.add_child(mp)
			mp.skeleton = mp.get_path_to(sk)
			_pecas.append(mp)
		var ik := sk.get_node_or_null("ArcoIK")
		if ik != null and ik.arco != null and ResourceLoader.exists("res://models/fusao/%s_arco.res" % nome):
			for ch in ik.arco.get_children():   # o arco da arte entra no lugar do arco do herói (mesma mira do arco_ik)
				_vis[ch] = (ch as Node3D).visible
				(ch as Node3D).visible = false
			var am := MeshInstance3D.new()
			am.mesh = load("res://models/fusao/%s_arco.res" % nome)
			var mt := StandardMaterial3D.new()   # metal escuro polido, dos dois lados (a malha do arco é fina)
			mt.albedo_color = Color(0.2, 0.2, 0.24)
			mt.metallic = 0.85
			mt.roughness = 0.3
			mt.cull_mode = BaseMaterial3D.CULL_DISABLED
			am.material_override = mt
			ik.arco.add_child(am)
			_pecas.append(am)
	else:
		var mao_m := COMPLETA.mat_mao(j.classe)
		for ch in sk.get_children():   # roupas, olhos e cabelo somem; o corpo e as manoplas ficam de metal (as mãos com dedos)
			if not ch is MeshInstance3D:
				continue
			var nm := String(ch.name)
			if nm.begins_with("SuperHero") or nm.begins_with("Manoplas"):
				_mats[ch] = (ch as MeshInstance3D).material_override
				(ch as MeshInstance3D).material_override = mao_m
			else:
				_vis[ch] = (ch as MeshInstance3D).visible
				(ch as MeshInstance3D).visible = false
		_asas = COMPLETA.montar(sk, j.classe)
		_pecas = ARM.pecas.duplicate()
		var cc: CombatController = j.get("combate")
		var arma: Node3D = null   # arco (negro) ou escudo (da cor da armadura) também viram lendários
		var ik := sk.get_node_or_null("ArcoIK")
		if ik != null and ik.get("arco") != null:
			arma = ik.arco
		elif cc != null and is_instance_valid(cc) and cc.tem_escudo() and cc.off_hand_mount != null:
			arma = cc.off_hand_mount
		if arma != null:
			var cor_arma: Color = COMPLETA.CORES[j.classe][0]
			for mi in arma.find_children("*", "MeshInstance3D", true, false):
				var mo := (mi as MeshInstance3D).material_override as StandardMaterial3D
				if mo != null:   # malha com material_override (brilho do refino): escurece/pinta também
					_mats[mi] = mo
					var mo2 := mo.duplicate() as StandardMaterial3D
					mo2.albedo_color = Color(cor_arma, mo.albedo_color.a)
					mo2.emission_enabled = false
					(mi as MeshInstance3D).material_override = mo2
					continue
				var antes := []
				for i in (mi as MeshInstance3D).get_surface_override_material_count():
					antes.append((mi as MeshInstance3D).get_surface_override_material(i))
					var base := (mi as MeshInstance3D).get_active_material(i)
					if base is StandardMaterial3D:
						var md := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						md.albedo_color = cor_arma * (0.5 if j.classe == "arqueiro" else 1.0)
						md.metallic = 0.9
						md.roughness = 0.3
						md.emission_enabled = false
						(mi as MeshInstance3D).set_surface_override_material(i, md)
				_sup[mi] = antes
	var luz := OmniLight3D.new()   # aura da fusão
	luz.light_color = cor()
	luz.light_energy = 1.4
	luz.omni_range = 5.0
	luz.position = Vector3(0, 1.4, 0)
	j.player.add_child(luz)
	var orb := Vfx.orbes(0.7, cor(), 20)
	orb.position.y = 0.1
	j.player.add_child(orb)
	orb.emitting = true
	_aura = [luz, orb]

## O herói inteiro dá lugar ao personagem do Blender; as malhas com pele seguem os ossos dele.
func _vestir_modelo(sk: Skeleton3D, caminho: String) -> void:
	var rosto := ROSTO.has(j.classe)
	var cabelo := false
	for ch in sk.get_children():   # corpo, roupa, cabelo e o que está preso nos ossos (aljava): o modelo já tem tudo
		if rosto and ch is MeshInstance3D:
			var nome := String(ch.name)
			if nome.begins_with("Eye"):   # olhos e sobrancelhas do herói
				continue
			if nome.begins_with("SuperHero") or nome.begins_with("Superhero"):
				_por_rosto(sk, ch as MeshInstance3D)
			if TIARA.has(j.classe) and nome.begins_with("Hair"):
				if (ch as MeshInstance3D).visible:
					cabelo = cabelo or not nome.begins_with("Hair_Beard")
				continue
		if COM_ARMAS.has(j.classe) and ch is BoneAttachment3D and (ch as BoneAttachment3D).bone_name in ["hand_r", "lowerarm_l"]:
			continue   # encaixes da espada e do escudo: só a malha da classe some (_por_arma)
		if ch is MeshInstance3D or ch is BoneAttachment3D:
			_vis[ch] = (ch as Node3D).visible
			(ch as Node3D).visible = false
	if TIARA.has(j.classe) and not cabelo:
		_por_cabelo(sk)
	var ik := sk.get_node_or_null("ArcoIK")
	var cena: Node = load(caminho).instantiate()
	for n in cena.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var destino: Node3D = sk
		if String(mi.name).begins_with("Asa_"):   # asa: presa nas costas, bate pela forma da malha
			_por_asa(sk, mi)
			continue
		if String(mi.name).begins_with("Cajado"):
			_por_cajado(sk, mi)
			continue
		if String(mi.name).begins_with("Espada"):
			_por_arma(sk, mi, "hand_r", Vector3(90, 0, 0))
			continue
		if String(mi.name).begins_with("Lanca"):
			_por_arma(sk, mi, "hand_r", Vector3.ZERO, true)
			continue
		if String(mi.name).begins_with("Escudo"):
			_por_arma(sk, mi, "lowerarm_l", Vector3(0, -90, 180))
			if mi.is_inside_tree():
				mi.position += FOLGA_ESCUDO
				if String(mi.name) == "Escudo_Urso":
					_escudo = mi
					_escudo_base = mi.basis
			continue
		if mi.skin == null:   # arco: entra no lugar do arco da classe
			if ik == null or ik.arco == null:
				continue
			for ch in ik.arco.get_children():
				if ch is Node3D:
					_vis[ch] = (ch as Node3D).visible
					(ch as Node3D).visible = false
			destino = ik.arco
			ik.corda = mi
		mi.owner = null
		mi.get_parent().remove_child(mi)
		destino.add_child(mi)
		mi.transform = Transform3D.IDENTITY
		if mi.skin != null:
			mi.skeleton = mi.get_path_to(sk)
		if mi.skin != null and mi.get_blend_shape_count() > 0:
			_capa = mi
		_pecas.append(mi)
	cena.free()
	if rosto and not TIARA.has(j.classe):
		_ap = Fit.find_node_of(_modelo, "AnimationPlayer") as AnimationPlayer
		if _ap != null:
			_anim_atk = Fit.find_anim(_ap, [Heroi.ANIMS[j.classe]["atk"]])
	if ik != null:
		ik.punhos = true

## Espada/escudo do modelo no encaixe da classe. A arma da classe continua lá (acerto e rastro do golpe), só não aparece.
func _por_arma(sk: Skeleton3D, mi: MeshInstance3D, osso: String, rot: Vector3, no_pivo := false) -> void:
	for ch in sk.get_children():
		var ba := ch as BoneAttachment3D
		if ba == null or ba.bone_name != osso or ba.get_child_count() == 0 or not ba.get_child(0) is Node3D:
			continue
		var base := ba.get_child(0) as Node3D
		var achou := false
		for m in ba.find_children("*", "MeshInstance3D", true, false):
			if m is WeaponTrail:
				continue
			achou = true
			_vis[m] = (m as Node3D).visible
			(m as Node3D).visible = false
		if not achou:   # guerreiro sem escudo
			continue
		mi.owner = null
		mi.get_parent().remove_child(mi)
		if no_pivo:   # lança: dentro do pivô da classe, que o player.gd leva para a frente na estocada
			base.add_child(mi)
			mi.transform = Transform3D.IDENTITY
		else:
			ba.add_child(mi)
			mi.transform = Transform3D(Basis.from_euler(rot * (PI / 180.0)), base.position)
		_pecas.append(mi)
		return

## Cabelo curto para o herói que só tinha capuz, na cor da barba dele (se tiver).
func _por_cabelo(sk: Skeleton3D) -> void:
	var cena: Node = load(CABELO_RESERVA).instantiate()
	for n in cena.find_children("Hair_SimpleParted*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var barba := sk.get_node_or_null("Hair_Beard") as MeshInstance3D
		if barba != null and barba.get_active_material(0) != null:
			mi.material_override = barba.get_active_material(0)
		mi.owner = null
		mi.get_parent().remove_child(mi)
		sk.add_child(mi)
		mi.transform = Transform3D.IDENTITY
		mi.skeleton = mi.get_path_to(sk)
		_pecas.append(mi)
	cena.free()

## Só a cabeça e o pescoço da malha do herói (o resto do corpo é a armadura), com a mesma pele e os mesmos materiais.
func _por_rosto(sk: Skeleton3D, corpo: MeshInstance3D) -> void:
	if corpo.mesh == null or corpo.skin == null:
		return
	var cabeca := {}
	for b in corpo.skin.get_bind_count():
		var nome := String(corpo.skin.get_bind_name(b))
		if nome == "" and corpo.skin.get_bind_bone(b) >= 0:
			nome = sk.get_bone_name(corpo.skin.get_bind_bone(b))
		if nome == "Head" or nome == "neck_01":
			cabeca[b] = true
	var malha := ArrayMesh.new()
	var mats := []
	for i in corpo.mesh.get_surface_count():
		var ar := corpo.mesh.surface_get_arrays(i)
		var ossos: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
		var nv: int = (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var k := ossos.size() / nv
		var dentro := PackedByteArray()
		dentro.resize(nv)
		for v in nv:
			var soma := 0.0
			for q in k:
				if cabeca.has(ossos[v * k + q]):
					soma += pesos[v * k + q]
			dentro[v] = 1 if soma > 0.6 else 0
		var idx: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		var novo := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if dentro[idx[t]] + dentro[idx[t + 1]] + dentro[idx[t + 2]] == 3:
				novo.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if novo.is_empty():
			continue
		ar[Mesh.ARRAY_INDEX] = novo
		for c in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):   # a malha feminina traz canais extras que esta cópia não aceita nem usa
			ar[c] = null
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if k == 8 else 0)
		mats.append(corpo.get_active_material(i))
	if mats.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "RostoFusao"
	mi.mesh = malha
	mi.skin = corpo.skin
	for i in mats.size():
		mi.set_surface_override_material(i, mats[i])
	_pecas.append(mi)
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)

func _por_asa(sk: Skeleton3D, mi: MeshInstance3D) -> void:
	var io := sk.find_bone("spine_03")
	if io < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = "spine_03"
	sk.add_child(ba)
	var t := mi.transform
	mi.owner = null
	mi.get_parent().remove_child(mi)
	ba.add_child(mi)
	mi.transform = sk.get_bone_global_rest(io).affine_inverse() * t
	_asas.append(mi)
	_pecas.append(ba)

## Cajado da fênix na mão direita (cajado_ik.gd); a magia sai do fogo dele.
func _por_cajado(sk: Skeleton3D, mi: MeshInstance3D) -> void:
	var ik := CAJADO_IK.new()
	ik.name = "CajadoIK"
	for mk in sk.find_children("Ponta", "Marker3D", true, false) + sk.find_children("MuzzlePoint", "Marker3D", true, false):
		var p: Node = mk
		while p != null and p != sk and not p is BoneAttachment3D:
			p = p.get_parent()
		if p is BoneAttachment3D and (p as BoneAttachment3D).bone_name == "hand_r":   # só os da mão direita
			ik.segue.append(mk)
			_pos_ponta[mk] = (mk as Node3D).position
	ik.ap = Fit.find_node_of(_modelo, "AnimationPlayer") as AnimationPlayer
	if ik.ap != null:
		var an: Dictionary = Heroi.ANIMS[j.classe]
		ik.anim_golpe = Fit.find_anim(ik.ap, [an["atk"]])
		ik.anim_defesa = Fit.find_anim(ik.ap, [an["def"]])
	sk.add_child(ik)
	var piv := Node3D.new()
	piv.top_level = true
	ik.add_child(piv)
	mi.owner = null
	mi.get_parent().remove_child(mi)
	piv.add_child(mi)
	mi.transform = Transform3D.IDENTITY
	ik.topo = Marker3D.new()
	ik.topo.position = FOGO_CAJADO
	piv.add_child(ik.topo)
	ik.cajado = piv
	_cajado = ik
	_pecas.append(ik)

func _desvestir() -> void:
	if _cajado != null and is_instance_valid(_cajado):
		_cajado.segue.clear()   # ainda roda até o fim do quadro: não pode mexer mais nos marcadores
	for mk in _pos_ponta:
		if is_instance_valid(mk):
			(mk as Node3D).position = _pos_ponta[mk]
	_pos_ponta.clear()
	_cajado = null
	_capa = null
	_escudo = null
	_ap = null
	_golpe = 0.0
	if _modelo != null and is_instance_valid(_modelo):
		var sk := Fit.find_node_of(_modelo, "Skeleton3D") as Skeleton3D
		var ik := sk.get_node_or_null("ArcoIK") if sk != null else null
		if ik != null:
			ik.corda = null
			ik.punhos = false
	for n in _pecas:
		if is_instance_valid(n):
			n.queue_free()
	_pecas.clear()
	_asas.clear()
	for mi in _mats:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_override = _mats[mi]
	_mats.clear()
	for mi in _sup:
		if is_instance_valid(mi):
			var antes: Array = _sup[mi]
			for i in antes.size():
				(mi as MeshInstance3D).set_surface_override_material(i, antes[i])
	_sup.clear()
	for mi in _vis:
		if is_instance_valid(mi):
			(mi as Node3D).visible = _vis[mi]
	_vis.clear()
	for n in _aura:
		if is_instance_valid(n):
			n.queue_free()
	_aura.clear()

func _process(delta: float) -> void:
	if not ativa or j == null:
		return
	_t += delta
	if j.player.model != _modelo:   # trocou de roupa/arma: veste de novo
		_desvestir()
		_vestir()
	if j.pet != null and is_instance_valid(j.pet) and j.pet.visible:   # pet recriado: continua dentro do herói
		j.pet.visible = false
		j.pet.set_process(false)
	if _ap != null and is_instance_valid(_ap):
		var batendo := _anim_atk != "" and _ap.is_playing() and _ap.current_animation == _anim_atk
		_golpe = move_toward(_golpe, 1.0 if batendo else 0.0, delta * (7.0 if batendo else 2.5))
	if _capa != null and is_instance_valid(_capa):
		var v: Vector3 = j.player.velocity
		var alvo := clampf(Vector2(v.x, v.z).length() / VEL_CAPA, 0.0, 0.85) + 0.06 + 0.05 * sin(_t * 5.0) + 0.35 * _golpe
		_capa.set_blend_shape_value(0, lerpf(_capa.get_blend_shape_value(0), minf(alvo, 1.0), minf(1.0, delta * 5.0)))
	if _escudo != null and is_instance_valid(_escudo):
		var pai := _escudo.get_parent() as Node3D
		var v := (pai.global_basis.orthonormalized() * _escudo_base).inverse() * Vector3.UP
		if Vector2(v.x, v.y).length() > 0.25:   # deitado não dá para saber onde é em cima: fica como está
			_escudo.basis = _escudo_base * Basis(Vector3.BACK, atan2(-v.x, v.y))
	for a in _asas:   # as asas batem devagar
		if is_instance_valid(a):
			if a is MeshInstance3D and (a as MeshInstance3D).get_blend_shape_count() > 0:   # asas de penas do Blender
				var b := 0.30 * sin(_t * 2.4)
				if _cajado != null and is_instance_valid(_cajado):
					b = lerpf(b, 0.95, _cajado.golpe) - 0.7 * _cajado.ergue
				b = lerpf(b, -0.7, _golpe)   # guerreiro: as asas abrem para a frente no golpe
				(a as MeshInstance3D).set_blend_shape_value(0, b)
				continue
			var s: float = a.get_meta("lado", 1.0)
			(a as Node3D).rotation.y = (-0.35 + 0.22 * sin(_t * 2.4)) * s
	if j.player.hp <= 0:
		separar("A fusão se desfez.")
	elif resta >= 0.0:
		resta -= delta
		if resta <= 0.0:
			separar("O tempo da fusão acabou.")
	elif not fera_viva(j):
		separar("A fera caiu! A fusão terminou — volte ao Rei.")
