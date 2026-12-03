extends CanvasLayer
class_name CombatHUD
## HUD de combate por toque (tablet de 11"), no canto inferior direito (ActionCluster):
## ATACAR grande, ESCUDO (segurar = bloquear; some se a classe não usa escudo) e 2 slots de habilidade.
## Ligado ao CombatController: trigger_attack(), set_blocking(), use_skill() (que devolve a recarga).

const CENA := preload("res://scenes/ui/CombatHUD.tscn")

var combat_controller: CombatController
var seguir: Node                  # some junto com este (o HUD principal, nas cenas e menus)
var jogo: Node
var _era_escudo := true

@onready var cluster: Control = $ActionCluster
@onready var basic_attack_btn: Button = $ActionCluster/BasicAttackBtn
@onready var shield_btn: Button = $ActionCluster/ShieldBtn
@onready var slots: Array = [$ActionCluster/Skill0, $ActionCluster/Skill1]

func _ready() -> void:
	_redondo(basic_attack_btn, Color(0.95, 0.35, 0.25))
	_redondo(shield_btn, Color(0.4, 0.7, 1.0))
	basic_attack_btn.pivot_offset = basic_attack_btn.size * 0.5
	shield_btn.pivot_offset = shield_btn.size * 0.5
	basic_attack_btn.pressed.connect(_atacar)
	basic_attack_btn.button_down.connect(func(): basic_attack_btn.scale = Vector2.ONE * 0.9)
	basic_attack_btn.button_up.connect(func(): basic_attack_btn.scale = Vector2.ONE)
	shield_btn.button_down.connect(_bloquear.bind(true))
	shield_btn.button_up.connect(_bloquear.bind(false))
	for s: SkillButtonSlot in slots:
		s.acionado.connect(_habilidade)

func _atacar() -> void:
	if combat_controller != null and is_instance_valid(combat_controller):
		combat_controller.trigger_attack()

func _bloquear(ativo: bool) -> void:
	shield_btn.scale = Vector2.ONE * (0.9 if ativo else 1.0)
	if combat_controller != null and is_instance_valid(combat_controller):
		combat_controller.set_blocking(ativo)

func _habilidade(i: int) -> void:
	if combat_controller == null or not is_instance_valid(combat_controller):
		return
	var cd: float = combat_controller.use_skill(i)
	if cd > 0.0:
		(slots[i] as SkillButtonSlot).start_cooldown(cd)
	elif jogo != null and combat_controller.skill(i) != null:
		jogo.say("%s recarregando: %.1f s" % [combat_controller.skill(i).skill_name, combat_controller.cooldown_restante(i)], 1.2)

## Todos os botões (para a câmera não girar quando o dedo está neles).
func botoes() -> Array:
	var r: Array = [basic_attack_btn, shield_btn]
	for s: SkillButtonSlot in slots:
		r.append(s.botao)
	return r

func _process(_d: float) -> void:
	var ver: bool = seguir == null or bool(seguir.get("visible"))
	if jogo != null and ver:
		var p = jogo.get("_painel")
		ver = not (p != null and is_instance_valid(p))   # menu aberto: esconde
	cluster.visible = ver
	if not ver:
		return
	var cc := combat_controller
	var ok := cc != null and is_instance_valid(cc)
	var escudo := ok and cc.has_shield_equipped()
	var defesa := ok and cc.tem_defesa()   # mago (redoma) e arqueiro (arco à frente) também defendem
	if not defesa and shield_btn.visible:   # trocou para classe sem defesa segurando o botão: solta a guarda
		_bloquear(false)
	shield_btn.visible = defesa
	if defesa and escudo != _era_escudo:
		_era_escudo = escudo
		for c in shield_btn.get_children():
			if c is SubViewportContainer:
				(c as Control).visible = escudo   # ícone do escudo só para quem tem escudo
			elif c is Label:
				(c as Label).text = "ESCUDO" if escudo else ""
		shield_btn.text = "" if escudo else "DEFESA"
	for i in slots.size():
		var s: SkillButtonSlot = slots[i]
		var sk: SkillData = cc.skill(i) if ok else null
		s.visible = sk != null
		if sk != null:
			s.definir(sk.skill_name)
			var falta: float = cc.cooldown_restante(i)
			if falta > 0.0 and not s.em_recarga():   # recarga iniciada por outro caminho (teclado, troca de herói)
				s.start_cooldown(falta)

func _redondo(b: Button, cor: Color) -> void:
	var tam := b.size.x
	for estado: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		var ligado := estado in ["pressed", "hover_pressed"]
		sb.bg_color = Color(0.05, 0.07, 0.12, 0.7 if ligado else 0.55)
		sb.border_color = Color(cor, 0.85 if ligado else 0.45)
		sb.set_border_width_all(5 if ligado else 3)
		sb.set_corner_radius_all(int(tam / 2.0))
		sb.shadow_color = Color(cor, 0.45 if ligado else 0.0)
		sb.shadow_size = 14 if ligado else 0
		b.add_theme_stylebox_override(estado, sb)
