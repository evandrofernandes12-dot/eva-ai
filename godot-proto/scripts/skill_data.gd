extends Resource
class_name SkillData
## Habilidade especial (botão HABILIDADE). O efeito sai no instante do impacto/conjuração (anim_trigger_skill).
## Campos vazios (spawn_scene, override_projectile) = o jogo usa o visual feito por código (leve para celular).

enum SkillType { GROUND_AOE, RADIAL_SLAM, WEAPON_BUFF, LEAP_SLAM, SPEAR_RAIN, ARROW_RAIN, METEOR }   # os 4 últimos: 2ª habilidade (habilidades2.gd)

@export var skill_name := ""
@export var cooldown := 10.0
@export var animation_name := ""           # animação da biblioteca (UAL) tocada ao usar
@export var skill_type: SkillType = SkillType.RADIAL_SLAM
@export var damage_multiplier := 1.0       # x o dano atual da arma (já com os bônus de nível/refino da loja)
@export var area_radius := 4.0
@export var duration := 0.0                # zona persistente (GROUND_AOE) ou tempo do encantamento (WEAPON_BUFF)
@export var tick_interval := 0.5           # GROUND_AOE: dano a cada tick
@export var spawn_scene: PackedScene       # círculo mágico / onda sísmica / projeção (vazio = visual por código)
@export var override_projectile: PackedScene   # WEAPON_BUFF: projétil trocado (vazio = flecha de fogo por código)
@export var buff_color := Color(1.0, 0.45, 0.1)
@export var trigger_delay := 0.4           # s até o impacto, quando a animação não tem Call Method Track
@export var forward_offset := 0.0          # m à frente do personagem onde a área nasce (onda do guerreiro)
@export var explosion_radius := 2.5        # WEAPON_BUFF: raio da explosão de cada flecha de fogo
@export var camera_trauma := 0.0           # tremor da câmera no impacto (0 a 1)

## Habilidade de cada classe.
static func da_classe(classe: String) -> SkillData:
	var s := SkillData.new()
	match classe:
		"mago":
			s.skill_name = "Conjuração"
			s.skill_type = SkillType.GROUND_AOE
			s.animation_name = "Spell_Simple_Shoot"
			s.cooldown = 12.0
			s.damage_multiplier = 0.45
			s.area_radius = 4.0
			s.duration = 4.0
			s.tick_interval = 0.5
			s.buff_color = Color(0.6, 0.22, 1.0)
			s.trigger_delay = 0.5
			s.camera_trauma = 0.4
		"lanceiro":
			s.skill_name = "Terremoto"
			s.skill_type = SkillType.RADIAL_SLAM
			s.animation_name = "NinjaJump_Land"
			s.cooldown = 8.0
			s.damage_multiplier = 3.2
			s.area_radius = 6.5
			s.buff_color = Color(0.95, 0.7, 0.4)
			s.trigger_delay = 0.3
			s.camera_trauma = 1.0
		"guerreiro":
			s.skill_name = "Onda de Espada"
			s.skill_type = SkillType.RADIAL_SLAM
			s.animation_name = "Sword_Regular_C"
			s.cooldown = 8.0
			s.damage_multiplier = 2.6
			s.area_radius = 2.2
			s.forward_offset = 10.0
			s.buff_color = Color(1.0, 0.8, 0.35)
			s.trigger_delay = 0.4
			s.camera_trauma = 0.75
		"arqueiro":
			s.skill_name = "Flechas de Fogo"
			s.skill_type = SkillType.WEAPON_BUFF   # + a flecha que se divide (combat_controller._flecha_mae)
			s.animation_name = ""                  # puxa a corda do arco (arco_ik.gd) em vez de animação
			s.cooldown = 15.0
			s.damage_multiplier = 1.3
			s.duration = 8.0
			s.buff_color = Color(1.0, 0.45, 0.1)
			s.explosion_radius = 2.5
			s.trigger_delay = 0.4                  # = SOLTA do arco_ik.gd
		_:
			return null
	return s

## Segunda habilidade de cada classe (2º botão; efeito em habilidades2.gd).
static func segunda_da_classe(classe: String) -> SkillData:
	var s := SkillData.new()
	match classe:
		"guerreiro":
			s.skill_name = "Salto Esmagador"
			s.skill_type = SkillType.LEAP_SLAM
			s.animation_name = "NinjaJump_Start"
			s.cooldown = 14.0
			s.damage_multiplier = 3.0
			s.area_radius = 4.5
			s.buff_color = Color(1.0, 0.75, 0.3)
			s.trigger_delay = 0.15
			s.camera_trauma = 0.85
		"lanceiro":
			s.skill_name = "Chuva de Lanças"
			s.skill_type = SkillType.SPEAR_RAIN
			s.animation_name = "OverhandThrow"
			s.cooldown = 16.0
			s.damage_multiplier = 1.6       # por lança (cada uma fere em 1,8 m)
			s.area_radius = 5.5
			s.buff_color = Color(0.45, 0.75, 1.0)
			s.trigger_delay = 0.35
		"arqueiro":
			s.skill_name = "Chuva de Flechas"
			s.skill_type = SkillType.ARROW_RAIN
			s.animation_name = ""            # puxa o arco (arco_ik.gd)
			s.cooldown = 14.0
			s.damage_multiplier = 0.55      # a cada 0,4 s na área
			s.area_radius = 4.5
			s.duration = 3.0
			s.buff_color = Color(1.0, 0.85, 0.45)
			s.trigger_delay = 0.4
		"mago":
			s.skill_name = "Meteoro"
			s.skill_type = SkillType.METEOR
			s.animation_name = "Spell_Simple_Shoot"
			s.cooldown = 18.0
			s.damage_multiplier = 4.0
			s.area_radius = 5.0
			s.buff_color = Color(1.0, 0.45, 0.1)
			s.trigger_delay = 0.45
			s.camera_trauma = 1.0
		_:
			return null
	return s
