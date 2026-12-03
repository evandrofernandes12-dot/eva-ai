extends Node
class_name CombatRegressionSuite
## Testes de regressão do combate (R001 a R005). Rodar sem tela (PC ou Termux):
##   godot --headless --path . res://scenes/tests/RegressionRunner.tscn
## Imprime [PASS]/[FAIL], salva user://last_regression_report.txt e sai com código 1 se algum falhar.

const RELATORIO := "user://last_regression_report.txt"

## Alvo de teste: corpo com vida e hurt() (como um inimigo).
class Alvo extends CharacterBody3D:
	var hp := 100
	var damage := 20
	var _dead := false
	func hurt(a: int) -> void:
		hp -= a

signal terminou(linhas: Array, falhas: int)

var sair := true                 # false: roda dentro do jogo (área de desenvolvedor) sem fechar o jogo
var origem := Vector3.ZERO       # onde o mundo de teste fica (no jogo: bem alto, longe de tudo)
var _linhas: Array[String] = []
var _falhas := 0
var _mundo: Node3D

func _ready() -> void:
	_mundo = Node3D.new()
	_mundo.name = "MundoTeste"
	add_child(_mundo)
	_mundo.position = origem
	_rodar.call_deferred()

func _rodar() -> void:
	_cabecalho()
	await _teste("R001", "WeaponData: refino +9 multiplica dano/defesa por 1,9", _r001)
	await _teste("R002", "CombatController: escudo acoplado na mão secundária", _r002)
	await _teste("R003", "WeaponInstance: hitbox liga e desliga limpa", _r003)
	await _teste("R004", "Projectile3D: instancia, voa, acerta o alvo e some", _r004)
	await _teste("R005", "AoEZone3D: acerta todos no raio, poupa conjurador e quem está fora", _r005)
	var fim := "RESULTADO: %d/5 passaram%s" % [5 - _falhas, "" if _falhas == 0 else "  (%d falharam)" % _falhas]
	_log(fim)
	var f := FileAccess.open(RELATORIO, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_linhas) + "\n")
		f.close()
		_log("Relatório salvo em " + ProjectSettings.globalize_path(RELATORIO))
	terminou.emit(_linhas, _falhas)
	if sair:
		get_tree().quit(1 if _falhas > 0 else 0)
	else:
		queue_free()

func _cabecalho() -> void:
	_log("=== Regressão do combate · %s · Godot %s ===" % [Time.get_datetime_string_from_system(), Engine.get_version_info().string])

func _log(s: String) -> void:
	print(s)
	_linhas.append(s)

## Roda um teste: a função devolve "" (passou) ou o motivo da falha.
func _teste(id: String, nome: String, f: Callable) -> void:
	var erro: String = await f.call()
	if erro == "":
		_log("[PASS] %s %s" % [id, nome])
	else:
		_falhas += 1
		_log("[FAIL] %s %s -> %s" % [id, nome, erro])
	for c in _mundo.get_children():
		c.queue_free()
	await get_tree().physics_frame

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _id_da_classe(cl: String) -> String:
	for id in Heroi.lista():
		if Heroi.lista()[id].classe == cl:
			return id
	return ""

## Jogador de teste com o modelo da classe e um CombatController preparado.
func _heroi(cl: String) -> Array:
	var dono := Alvo.new()
	_mundo.add_child(dono)
	dono.global_position = origem
	var m := Heroi.montar(_id_da_classe(cl), true, false, {})
	dono.add_child(m)
	var cc := CombatController.new()
	cc.dono = dono
	dono.add_child(cc)
	cc.preparar(m, cl, 0, 0)
	return [dono, cc]

# ---- testes ----
func _r001() -> String:
	var d := WeaponData.new()
	d.base_damage = 10.0
	d.defense_bonus = 0.5
	d.refine_level = 9
	if not is_equal_approx(d.damage(), 19.0):
		return "dano %.2f (esperado 19,00)" % d.damage()
	if not is_equal_approx(d.defense(), 0.92):   # 0,5 x 1,9 = 0,95 passa do teto
		return "defesa %.3f (esperado teto 0,92)" % d.defense()
	if WeaponData.refino_de_nivel(95) != 9 or WeaponData.refino_de_nivel(100) != 9 or WeaponData.refino_de_nivel(9) != 0:
		return "refino_de_nivel errado"
	return ""

func _r002() -> String:
	var g := _heroi("guerreiro")
	var cc: CombatController = g[1]
	if cc.off_hand_mount == null:
		return "off_hand_mount não foi criado"
	if not cc.has_shield_equipped():
		return "guerreiro sem escudo na mão secundária"
	if cc.secundaria.data.slot != WeaponData.Slot.OFF_HAND:
		return "escudo fora do slot OFF_HAND"
	cc.set_blocking(true)
	if not cc.blocking:
		return "set_blocking(true) não ligou"
	var passa := cc.dano_em_guarda(100)
	if passa != 35:
		return "escudo deixou passar %d de 100 (esperado 35)" % passa
	cc.set_blocking(false)
	var a := _heroi("arqueiro")
	if (a[1] as CombatController).has_shield_equipped():
		return "arqueiro aparece com escudo"
	return ""

func _r003() -> String:
	var g := _heroi("guerreiro")
	var cc: CombatController = g[1]
	var w := cc.principal
	if w == null or w.hitbox == null:
		return "espada sem hitbox"
	if w.hitbox.monitoring:
		return "hitbox começou ligada"
	w.ligar_hitbox()
	if not w.hitbox.monitoring:
		return "ligar_hitbox não ligou"
	await _quadros(2)
	w.desligar_hitbox()
	await _quadros(2)
	if w.hitbox.monitoring:
		return "desligar_hitbox não desligou"
	if w.acertos() != 0:
		return "acertou %d sem alvo" % w.acertos()
	return ""

func _r004() -> String:
	var atirador := Alvo.new()
	_mundo.add_child(atirador)
	atirador.global_position = origem
	var alvo := Alvo.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cs.shape = cap
	cs.position.y = 1.0
	alvo.add_child(cs)
	_mundo.add_child(alvo)
	alvo.global_position = origem + Vector3(0, 0, -6)
	var p := Projectile3D.lancar(_mundo, origem + Vector3(0, 1.2, 0), alvo, Projectile3D.Modo.ARROW, 13, null, {"atirador": atirador, "alvos": [alvo]})
	if not is_instance_valid(p) or not p.is_inside_tree():
		return "não entrou na cena"
	if p.collision_mask & Hurtbox3D.CAMADA == 0:
		return "máscara sem a camada das hurtboxes"
	for i in 120:
		await get_tree().physics_frame
		if alvo.hp < 100:
			break
	if alvo.hp != 87:
		return "alvo ficou com %d de vida (esperado 87)" % alvo.hp
	if atirador.hp != 100:
		return "acertou o próprio atirador"
	await _quadros(50)
	if is_instance_valid(p) and p.is_inside_tree() and not p.is_queued_for_deletion():
		return "projétil não sumiu depois do impacto"
	return ""

func _r005() -> String:
	var dentro: Array = []
	for x: float in [-1.5, 1.5]:
		var a := Alvo.new()
		_mundo.add_child(a)
		a.global_position = origem + Vector3(x, 0, 0)
		Hurtbox3D.em(a, 0.45, 1.8)
		dentro.append(a)
	var fora := Alvo.new()
	_mundo.add_child(fora)
	fora.global_position = origem + Vector3(12, 0, 0)
	Hurtbox3D.em(fora, 0.45, 1.8)
	var conj := Alvo.new()
	_mundo.add_child(conj)
	conj.global_position = origem
	Hurtbox3D.em(conj, 0.45, 1.8)
	var z := AoEZone3D.new()
	z.conjurador = conj
	z.dano = 25
	z.raio = 4.0
	z.estilo = "corte"
	_mundo.add_child(z)
	z.global_position = origem
	await _quadros(6)
	for a: Alvo in dentro:
		if a.hp != 75:
			return "alvo no raio ficou com %d (esperado 75)" % a.hp
	if fora.hp != 100:
		return "acertou alvo fora do raio"
	if conj.hp != 100:
		return "acertou o conjurador"
	await _quadros(40)
	if is_instance_valid(z) and not z.is_queued_for_deletion():
		return "zona instantânea não sumiu"
	return ""
