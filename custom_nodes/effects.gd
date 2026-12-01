class_name Effects
extends RefCounted
## Atalhos para criar ModifierValues e aplicar bônus de atributos.


static func percent(value: float, source: String) -> ModifierValue:
	var mv := ModifierValue.new()
	mv.type = ModifierValue.Type.PERCENT_BASED
	mv.percent_value = value
	mv.source = source
	return mv


static func flat(value: int, source: String) -> ModifierValue:
	var mv := ModifierValue.new()
	mv.type = ModifierValue.Type.FLAT
	mv.flat_value = value
	mv.source = source
	return mv


## Aplica um modificador permanente (até o fim da batalha).
static func add(unit: BattleUnit, type: Modifier.Type, value: ModifierValue) -> void:
	var modifier := unit.modifier_handler.get_modifier(type)
	if modifier:
		modifier.add_new_value(value)


static func remove(unit: BattleUnit, type: Modifier.Type, source: String) -> void:
	var modifier := unit.modifier_handler.get_modifier(type)
	if modifier:
		modifier.remove_value(source)


## Aumenta a vida máxima da cópia de batalha (todas as tiers) e cura o mesmo valor.
static func add_max_health_percent(unit: BattleUnit, pct: float) -> void:
	if is_zero_approx(pct):
		return
	var before := unit.stats.get_max_health()
	var new_values: Array[int] = []
	for hp: int in unit.stats.max_health:
		new_values.append(maxi(1, roundi(hp * (1.0 + pct))))
	unit.stats.max_health = new_values
	var gained := unit.stats.get_max_health() - before
	unit.stats.health = clampi(unit.stats.health + gained, 1, unit.stats.get_max_health())


static func add_max_health_flat(unit: BattleUnit, amount: int) -> void:
	if amount == 0:
		return
	var new_values: Array[int] = []
	for hp: int in unit.stats.max_health:
		new_values.append(maxi(1, hp + amount))
	unit.stats.max_health = new_values
	unit.stats.health = clampi(unit.stats.health + amount, 1, unit.stats.get_max_health())


## Reduz (ou aumenta) a mana máxima da cópia de batalha. pct negativo = habilidade mais barata.
static func scale_max_mana(unit: BattleUnit, pct: float) -> void:
	if unit.stats.max_mana <= 0 or is_zero_approx(pct):
		return
	unit.stats.max_mana = maxi(10, roundi(unit.stats.max_mana * (1.0 + pct)))


static func add_range(unit: BattleUnit, tiles: int) -> void:
	if tiles == 0 or unit.stats.is_melee():
		return
	unit.stats.attack_range = clampi(unit.stats.attack_range + tiles, 1, UnitStats.MAX_ATTACK_RANGE)
	unit.detect_range.stats = unit.stats
