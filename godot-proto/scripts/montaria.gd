extends Node
## Montaria: do nível 50 do pet em diante o herói monta nele (botão MONTAR). O pet carrega o herói mais
## rápido que a pé e golpeia junto. Desmonta sozinho ao entrar em prédio ou barco, cair, fundir ou trocar de pet.

const NIVEL := 50
const POSE := preload("res://scripts/monta_pose.gd")
const VEL := 1.75          # velocidade montado (a pé = 1)
const VEL_CORRE := 2.4     # montado com CORRER ligado
const GOLPE_RAIO := 3.2    # o pet morde/dá patada em quem estiver a esta distância quando o herói ataca
const GOLPE_RECARGA := 1.2
## Por pet (medidas do nível 50, no espaço dele: a frente é -Z): sela = [altura, z] do quadril do herói; osso =
## [osso do dorso, altura dele parado], para a sela subir e descer com o galope; voo = altura do chão parado e
## andando; cresce = a fênix aumenta para aguentar o mago; pernas = [abre, frente, desce].
const PET := {
	"cavalo": {"sela": Vector2(1.42, 0.1), "osso": ["", 0.0], "voo": [-0.15, 0.6], "cresce": 1.0, "pernas": [0.55, 0.75, 0.55]},
	"urso": {"sela": Vector2(1.58, 0.0), "osso": ["RigSpine2_012", 1.308], "voo": [0.0, 0.0], "cresce": 1.0, "pernas": [0.8, 0.75, 0.35]},
	"lobo": {"sela": Vector2(1.29, -0.3), "osso": ["Bauch_001_04", 1.158], "voo": [0.0, 0.0], "cresce": 1.0, "pernas": [0.45, 0.85, 0.45]},
	"fenix": {"sela": Vector2(0.08, -0.75), "osso": ["B_Spine_02", -0.137], "voo": [1.7, 2.0], "cresce": 1.8, "pernas": [0.45, 0.85, 0.45]},
}
## O modelo do cavalo só tem o galope (uma forma por quadro): parado, a mistura destes instantes (0 a 1) deixa
## as quatro pernas debaixo do corpo.
const CAVALO_PARADO := [0.9, 0.1, 0.3]

var j: Node
var ativa := false
var altura := 0.0          # quanto o herói está acima do chão (a câmera sobe junto)
var _pet: Node3D
var _tipo := ""
var _modelo: Node3D
var _pos0 := Vector3.ZERO  # posição do modelo a pé
var _quadril := Vector3.ZERO   # quadril (descanso) no espaço do jogador, com o modelo a pé
var _pose: SkeletonModifier3D
var _t := 0.0
var _vel := 0.0
var _voo := 0.0
var _cresce := 1.0
var _cd := 0.0
var _sk_pet: Skeleton3D
var _osso := -1
var _formas: MeshInstance3D   # malha do cavalo

func _ready() -> void:
	j.player.attacked.connect(_golpe)

## "" se pode montar agora; senão, o motivo.
func motivo() -> String:
	if not j.pet_obtido or j.pet == null or not is_instance_valid(j.pet):
		return "Você ainda não tem um pet."
	if j.pet_nivel < NIVEL:
		return "Seu pet aguenta você a partir do nível %d." % NIVEL
	if j._dentro != "" or j._trans:
		return "Aqui dentro não dá para montar."
	if j.player._dead or j.player.hp <= 0:
		return "Agora não dá para montar."
	if j.fusao != null and (j.fusao.ativa or j.fusao._transf):
		return "Separe-se do pet antes de montar."
	if j.mundo != null and not j.mundo._viagem.is_empty():
		return "No barco não dá para montar."
	return ""

func mostrar_botao() -> bool:
	return ativa or motivo() == ""

func botao() -> void:
	if ativa:
		desmontar()
		return
	var m := motivo()
	if m != "":
		j.say(m, 3.0)
		return
	montar()

func montar() -> void:
	_pet = j.pet
	_tipo = j._pet_tipo
	if not PET.has(_tipo) or not _sentar():
		return
	_pet.set_process(false)
	_pet.visible = true
	_pet.estado = "montado"   # não sai para atacar sozinho
	ativa = true
	_sk_pet = Fit.find_node_of(_pet, "Skeleton3D") as Skeleton3D
	_osso = _sk_pet.find_bone(PET[_tipo].osso[0]) if _sk_pet != null and PET[_tipo].osso[0] != "" else -1
	_formas = null
	if _tipo == "cavalo" and _pet._modelo != null:
		for mi: MeshInstance3D in _pet._modelo.find_children("*", "MeshInstance3D", true, false):
			if mi.get_blend_shape_count() > 3:
				_formas = mi
	_vel = 0.0
	_voo = PET[_tipo].voo[0]
	_cresce = 1.0
	j.player.montado = true
	j.player.mult_monta = VEL
	j.player.mult_monta_corre = VEL_CORRE
	_por(0.0)
	Vfx.faiscas(j, j.player.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.5), 20, 1.2)
	Som.efeito("magia", j.player.global_position, -8.0)

func desmontar() -> void:
	if not ativa:
		return
	ativa = false
	altura = 0.0
	var p = j.player
	p.montado = false
	if _pose != null and is_instance_valid(_pose):
		_pose.queue_free()
	_pose = null
	if _modelo != null and is_instance_valid(_modelo):
		_modelo.position = _pos0
	_modelo = null
	if _pet != null and is_instance_valid(_pet) and not _pet.is_queued_for_deletion():
		_pet.estado = "paira" if _tipo == "fenix" else "segue"
		_pet.global_position = p.global_position + p.global_basis.x * 1.8 + Vector3(0, 1.5 if _tipo == "fenix" else 0.0, 0)
		_pet._corpo.scale = Vector3.ONE * _pet._escala()
		_pet.set_process(true)
	_pet = null

## Senta o modelo atual do herói (também quando ele troca de personagem montado).
func _sentar() -> bool:
	var sk := Fit.find_node_of(j.player.model, "Skeleton3D") as Skeleton3D
	if sk == null:
		return false
	var ps := POSE.new()
	if not ps.preparar(sk):
		ps.free()
		return false
	var pernas: Array = PET[_tipo].pernas
	ps.abre = pernas[0]
	ps.frente = pernas[1]
	ps.desce = pernas[2]
	sk.add_child(ps)
	sk.move_child(ps, 0)   # antes do arco e do cajado, que miram a partir do corpo já sentado
	_pose = ps
	_modelo = j.player.model
	_pos0 = _modelo.position
	_quadril = j.player.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_rest(ps._i.pelvis).origin)
	return true

func _process(delta: float) -> void:
	if not ativa:
		return
	var fora: bool = j._dentro == "" and (j.mundo == null or j.mundo._viagem.is_empty())
	if not fora or j.player._dead or j.pet != _pet or not is_instance_valid(_pet) or j.fusao.ativa or j.fusao._transf or j.pet_nivel < NIVEL:
		desmontar()
		return
	if j.player.model != _modelo and not _sentar():
		desmontar()
		return
	_cd = maxf(0.0, _cd - delta)
	_por(delta)

## Põe o pet debaixo do herói e o herói na sela.
func _por(delta: float) -> void:
	var p = j.player
	var cfg: Dictionary = PET[_tipo]
	_t += delta
	var v: Vector3 = p.get_real_velocity() if delta > 0.0 else Vector3.ZERO
	_vel = lerpf(_vel, Vector2(v.x, v.z).length(), minf(1.0, 8.0 * delta))
	var anda := clampf(_vel / 6.0, 0.0, 1.0)
	_cresce = move_toward(_cresce, cfg.cresce, delta * 3.0) if delta > 0.0 else 1.0
	var esc: float = _pet._escala() * _cresce
	_pet._corpo.scale = Vector3.ONE * esc
	var alvo := lerpf(cfg.voo[0], cfg.voo[1], anda)
	_voo = lerpf(_voo, alvo, minf(1.0, 3.0 * delta))
	var y := _voo
	if cfg.voo[1] > 0.0:
		y += sin(_t * 2.0) * 0.06 * clampf(_voo / 0.6, 0.0, 1.0)
	var f := Vector3(p.global_basis.z.x, 0, p.global_basis.z.z).normalized()
	_pet.global_basis = Basis(Vector3.UP, atan2(-f.x, -f.z))
	_pet.global_position = p.global_position + f * (cfg.sela.y * esc) + Vector3(0, y, 0)   # a sela fica bem no lugar do herói
	_animar(delta, anda)
	var sela: float = y + (cfg.sela.x + _balanco(anda)) * esc
	_modelo.position = _pos0 + Vector3(-_quadril.x, sela - _quadril.y, -_quadril.z)
	altura = maxf(0.0, _modelo.position.y - _pos0.y)

## Quanto o dorso subiu ou desceu com o passo do pet (o cavalo não tem esqueleto: balanço calculado).
func _balanco(anda: float) -> float:
	if _osso >= 0:
		var o: Vector3 = _pet._corpo.global_transform.affine_inverse() * (_sk_pet.global_transform * _sk_pet.get_bone_global_pose(_osso).origin)
		return clampf(o.y - float(PET[_tipo].osso[1]), -0.35, 0.35)
	return absf(sin(_t * 8.0)) * 0.05 * anda

func _animar(delta: float, anda: float) -> void:
	if _tipo == "fenix":
		if _pet._anim != null and _pet._anim.get_animation_list().size() > 0:
			Fit.play(_pet._anim, _pet._anim.get_animation_list()[0], true, lerpf(0.9, 1.4, anda))
		for a in _pet._asas:
			a[0].rotation.z = a[1] * (sin(_t * 7.0) * 0.6 + 0.1)
		return
	_pet._t += delta
	_pet._vel = _vel
	_pet._animar(delta)
	if _tipo == "cavalo" and anda < 0.06 and _formas != null and is_instance_valid(_formas):
		_pet._anim.stop(true)
		var n := _formas.get_blend_shape_count()
		for i in n:
			_formas.set_blend_shape_value(i, 0.0)
		for q: float in CAVALO_PARADO:
			_formas.set_blend_shape_value(int(n * q), 1.0 / CAVALO_PARADO.size())

## O herói atacou: o pet golpeia junto quem estiver perto.
func _golpe() -> void:
	if not ativa or _cd > 0.0:
		return
	var alvo: Node3D = _pet._inimigo(GOLPE_RAIO)
	if alvo == null:
		return
	_cd = GOLPE_RECARGA
	alvo.hurt(_pet._dano())
	j.flash(alvo.global_position + Vector3(0, 0.9, 0), Color(1.0, 0.9, 0.7), 0.5, 0.2)
