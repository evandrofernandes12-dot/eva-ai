extends Resource
class_name WeaponData
## Dados de uma arma (ou item de mão secundária): modelo, mão, tipo de ataque, projétil, dano/defesa base,
## refino 0 a 9 (+10% de dano ou defesa por nível) e cor do brilho (efeitos elementais).

enum Slot { MAIN_HAND, OFF_HAND }        # mão direita: espada, lança, cajado · mão esquerda: escudo, arco, orbe/chama
enum AttackType { MELEE, RANGED, SHIELD }

@export var weapon_name := ""
@export var weapon_scene: PackedScene
@export var slot: Slot = Slot.MAIN_HAND
@export var attack_type: AttackType = AttackType.MELEE
@export var projectile_scene: PackedScene   # flecha do arco, magia do cajado/orbe (vazio = o jogo cria o projétil por código)
@export var base_damage := 10.0
@export var defense_bonus := 0.0            # escudo: fração do dano bloqueado em guarda (0,75 = bloqueia 75%)
@export_range(0, 9) var refine_level := 0
@export var custom_glow_color := Color(1.0, 0.85, 0.45)

## Dano com o refino (+10% por nível).
func damage() -> float:
	return base_damage * (1.0 + 0.1 * refine_level)

## Bloqueio com o refino (+10% do bônus por nível, no máximo 92%).
func defense() -> float:
	return minf(0.92, defense_bonus * (1.0 + 0.1 * refine_level))

## Refino a partir do nível do item no jogo (0 a 100): cada 10 níveis = +1 de refino.
static func refino_de_nivel(nivel: int) -> int:
	return clampi(nivel / 10, 0, 9)
