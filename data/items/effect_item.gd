class_name EffectItem
extends Item
## Item com atributos e efeitos configuráveis direto no .tres.
## Deixe em 0/false o que não for usar.

@export_group("Atributos")
## +% de dano de ataque (0.15 = +15%).
@export var attack_damage_pct := 0.0
## +% de velocidade de ataque.
@export var attack_speed_pct := 0.0
@export var armor := 0
## + poder de habilidade (1 = +1% de efeito das habilidades).
@export var ability_power := 0
## +% de vida máxima.
@export var max_health_pct := 0.0
## Mana extra no início da batalha.
@export var start_mana := 0
## + chance de crítico (0-1).
@export var crit_chance := 0.0
@export var lifesteal := 0.0
## +% de velocidade de movimento.
@export var move_speed_pct := 0.0
## + alcance (só unidades à distância).
@export var range_bonus := 0
## Regeneração por segundo (fração da vida máxima).
@export var regen_pct := 0.0

@export_group("Efeitos")
## Dá Superaquecimento ao portador.
@export var grants_overheat := false
## A cada N ataques, um Curto-Circuito no alvo (0 = desligado).
@export var short_circuit_every := 0
@export var short_circuit_damage := 10
@export var short_circuit_radius := 1.2
## Abaixo desta vida (0-1) ganha um escudo uma vez (0 = desligado).
@export var shield_below_pct := 0.0
## Tamanho do escudo (fração da vida máxima).
@export var shield_amount_pct := 0.0
## Mana devolvida depois de lançar a habilidade.
@export var mana_after_cast := 0
## Sobrevive a um golpe letal com 1 de vida e solta um Curto-Circuito.
@export var cheat_death := false
## Ignora os primeiros N atordoamentos.
@export var stun_immunity := 0


func apply_modifiers(mod_handler: ModifierHandler) -> void:
	super(mod_handler)
	var source := _get_unique_id()
	if attack_damage_pct != 0.0:
		_add(mod_handler, Modifier.Type.UNIT_AD, Effects.percent(attack_damage_pct, source))
	if attack_speed_pct != 0.0:
		_add(mod_handler, Modifier.Type.UNIT_ATKSPEED, Effects.percent(attack_speed_pct, source))
	if armor != 0:
		_add(mod_handler, Modifier.Type.UNIT_ARMOR, Effects.flat(armor, source))
	if ability_power != 0:
		_add(mod_handler, Modifier.Type.UNIT_AP, Effects.flat(ability_power, source))


func remove_modifiers(mod_handler: ModifierHandler) -> void:
	super(mod_handler)
	var source := _get_unique_id()
	for type: Modifier.Type in [Modifier.Type.UNIT_AD, Modifier.Type.UNIT_ATKSPEED, Modifier.Type.UNIT_ARMOR, Modifier.Type.UNIT_AP]:
		var modifier := mod_handler.get_modifier(type)
		if modifier:
			modifier.remove_value(source)


func apply_battle_stats(unit: BattleUnit) -> void:
	Effects.add_max_health_percent(unit, max_health_pct)
	if start_mana > 0 and unit.stats.max_mana > 0:
		unit.stats.mana = mini(unit.stats.mana + start_mana, unit.stats.max_mana)
	unit.status.bonus_crit_chance += crit_chance
	unit.status.bonus_lifesteal += lifesteal
	unit.move_speed_bonus += move_speed_pct
	Effects.add_range(unit, range_bonus)
	if regen_pct > 0.0:
		unit.status.set_regen("item_" + _get_unique_id(), regen_pct)
	if grants_overheat:
		unit.add_overheat()
	if stun_immunity > 0:
		unit.status.stun_immunity_charges += stun_immunity
	if short_circuit_every > 0:
		unit.attack_landed.connect(_on_attack_landed.bind(unit, {"count": 0}))
	if shield_below_pct > 0.0 and shield_amount_pct > 0.0:
		unit.status.on_low_health(shield_below_pct, _emergency_shield.bind(unit))
	if mana_after_cast > 0:
		unit.ability_finished.connect(_on_ability_finished.bind(unit))
	if cheat_death:
		unit.status.death_savers.append(_cheat_death.bind(unit))


func _add(mod_handler: ModifierHandler, type: Modifier.Type, value: ModifierValue) -> void:
	var modifier := mod_handler.get_modifier(type)
	if modifier:
		modifier.add_new_value(value)


func _on_attack_landed(target: Variant, unit: BattleUnit, state: Dictionary) -> void:
	state.count += 1
	if state.count % short_circuit_every == 0 and Fx.is_alive(target):
		Fx.short_circuit(unit, target.global_position, short_circuit_radius, short_circuit_damage)


func _emergency_shield(unit: BattleUnit) -> void:
	if Fx.is_alive(unit):
		unit.add_shield(roundi(unit.stats.get_max_health() * shield_amount_pct))


func _on_ability_finished(unit: BattleUnit) -> void:
	if Fx.is_alive(unit):
		unit.gain_mana(mana_after_cast)


func _cheat_death(unit: BattleUnit) -> bool:
	if not is_instance_valid(unit):
		return false
	unit.stats.health = 1
	Fx.float_text(unit, unit.global_position, "fusivel queimou!", Fx.COLOR_ELECTRIC)
	Fx.short_circuit(unit, unit.global_position, 1.5, short_circuit_damage)
	return true
