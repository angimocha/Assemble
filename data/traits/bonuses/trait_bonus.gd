@abstract
class_name TraitBonus
extends Resource

## false = só os membros da composição recebem; true = todos os aliados do time.
@export var affects_all_allies := false


@abstract
func apply_bonus(battle_unit: BattleUnit) -> void
