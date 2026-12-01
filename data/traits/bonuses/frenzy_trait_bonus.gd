class_name FrenzyTraitBonus
extends TraitBonus
## Robôs de Combate: armadura extra e, abaixo de um limite de vida,
## entram em frenesi (+vel. de ataque).

@export var armor := 3
## Limite de vida para o frenesi (0.5 = 50%).
@export_range(0.05, 1.0) var hp_threshold := 0.5
## +% de vel. de ataque no frenesi.
@export var frenzy_attack_speed := 0.4
@export var frenzy_color := Color.CRIMSON


func apply_bonus(unit: BattleUnit) -> void:
	var source := "trait_%s" % get_instance_id()
	if armor != 0:
		Effects.add(unit, Modifier.Type.UNIT_ARMOR, Effects.flat(armor, source))
	unit.status.on_low_health(hp_threshold, _enter_frenzy.bind(unit, source))


func _enter_frenzy(unit: BattleUnit, source: String) -> void:
	if not Fx.is_alive(unit):
		return
	Effects.add(unit, Modifier.Type.UNIT_ATKSPEED, Effects.percent(frenzy_attack_speed, source + "_frenesi"))
	unit.modulate = frenzy_color
	Fx.float_text(unit, unit.global_position, "frenesi!", frenzy_color)
