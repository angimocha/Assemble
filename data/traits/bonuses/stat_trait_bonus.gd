class_name StatTraitBonus
extends TraitBonus
## Bônus genérico de composição: some atributos no início da batalha.
## Deixe em 0 o que não for usar.

@export_group("Atributos")
## +% de dano de ataque (0.1 = +10%).
@export var attack_damage_pct := 0.0
## +% de velocidade de ataque.
@export var attack_speed_pct := 0.0
## + poder de habilidade (1 ponto = +1% de efeito das habilidades).
@export var ability_power := 0
@export var armor := 0
## +% de vida máxima.
@export var max_health_pct := 0.0
## + chance de crítico (0-1).
@export var crit_chance := 0.0
## + dano crítico (somado ao multiplicador).
@export var crit_damage := 0.0
## Roubo de vida (0-1).
@export var lifesteal := 0.0
## +% de velocidade de movimento.
@export var move_speed_pct := 0.0
## + alcance (só para unidades à distância).
@export var range_bonus := 0

@export_group("Mana e sustento")
## Mana extra no início da batalha.
@export var start_mana := 0
## Muda o custo da habilidade (-0.2 = 20% mais barata).
@export var mana_cost_pct := 0.0
## Regeneração por segundo (fração da vida máxima).
@export var regen_pct := 0.0
## Escudo no início (fração da vida máxima).
@export var shield_pct := 0.0

@export_group("Comportamento")
## Salta para a retaguarda inimiga no início da batalha.
@export var jump_to_backline := false


func apply_bonus(unit: BattleUnit) -> void:
	var source := "trait_%s" % get_instance_id()
	if attack_damage_pct != 0.0:
		Effects.add(unit, Modifier.Type.UNIT_AD, Effects.percent(attack_damage_pct, source))
	if attack_speed_pct != 0.0:
		Effects.add(unit, Modifier.Type.UNIT_ATKSPEED, Effects.percent(attack_speed_pct, source))
	if ability_power != 0:
		Effects.add(unit, Modifier.Type.UNIT_AP, Effects.flat(ability_power, source))
	if armor != 0:
		Effects.add(unit, Modifier.Type.UNIT_ARMOR, Effects.flat(armor, source))
	if max_health_pct != 0.0:
		Effects.add_max_health_percent(unit, max_health_pct)
	unit.status.bonus_crit_chance += crit_chance
	unit.status.bonus_crit_damage += crit_damage
	unit.status.bonus_lifesteal += lifesteal
	unit.move_speed_bonus += move_speed_pct
	Effects.add_range(unit, range_bonus)
	Effects.scale_max_mana(unit, mana_cost_pct)
	if start_mana > 0 and unit.stats.max_mana > 0:
		unit.stats.mana = mini(unit.stats.mana + start_mana, unit.stats.max_mana)
	if regen_pct > 0.0:
		unit.status.set_regen(source, regen_pct)
	if shield_pct > 0.0:
		unit.add_shield(roundi(unit.stats.get_max_health() * shield_pct))
	if jump_to_backline:
		Passives.jump_to_backline.call_deferred(unit)
