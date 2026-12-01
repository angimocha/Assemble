class_name Trait
extends Resource

const HIGHLIGHT_COLOR_CODE := Color("fafa82")

@export var name: String
@export var icon: Texture
@export_multiline var description: String

@export_range(1, 5) var levels: int
@export var unit_requirements: Array[int]
@export var trait_bonuses: Array[TraitBonus]
## true = composição de função (Tanque, Suporte...); false = família do GDD.
@export var is_role := false
## Texto de cada nível (mostrado no detalhe da composição).
@export_multiline var level_descriptions: Array[String]


static func get_unique_traits_for_units(units: Array[Unit]) -> Array[Trait]:
	var traits: Array[Trait] = []
	
	for unit: Unit in units:
		for trait_data: Trait in unit.stats.traits:
			if not traits.has(trait_data):
				traits.append(trait_data)
	
	return traits


## Conta unidades únicas (por nome) de cada trait numa lista de UnitStats.
static func count_unique_units(stats_list: Array) -> Dictionary[Trait, int]:
	var names_by_trait := {}
	for s: UnitStats in stats_list:
		if s.is_summon:
			continue
		for t: Trait in s.traits:
			if not names_by_trait.has(t):
				names_by_trait[t] = []
			if not names_by_trait[t].has(s.name):
				names_by_trait[t].append(s.name)
	var result: Dictionary[Trait, int] = {}
	for t: Trait in names_by_trait:
		result[t] = names_by_trait[t].size()
	return result


static func get_trait_names(traits: Array[Trait]) -> PackedStringArray:
	var trait_names: PackedStringArray = []
	
	for current_trait in traits:
		trait_names.append(current_trait.name)
		
	return trait_names


func get_unique_unit_count(units: Array[Unit]) -> int:
	units = units.filter(
		func(unit: Unit):
			return unit.stats.traits.has(self)
	)
	
	var unique_units: Array[String] = []
	
	for unit: Unit in units:
		if not unique_units.has(unit.stats.name):
			unique_units.append(unit.stats.name)
	
	return unique_units.size()


func get_active_bonus(unit_count: int) -> TraitBonus:
	var reached_levels := _get_reached_levels(unit_count)
	if reached_levels.is_empty():
		return null
	
	if trait_bonuses.size() < reached_levels.size():
		return null
	
	return trait_bonuses[reached_levels.size()-1]


func get_levels_bbcode(unit_count: int) -> String:
	var code: PackedStringArray = []
	var reached_levels := _get_reached_levels(unit_count)
	
	for i: int in levels:
		if i == (reached_levels.size()-1):
			code.append("[color=#%s]%s[/color]" % [HIGHLIGHT_COLOR_CODE.to_html(false), unit_requirements[i]])
		else:
			code.append(str(unit_requirements[i]))
		
	return "/".join(code)


func is_active(unique_unit_count: int) -> bool:
	return unique_unit_count >= unit_requirements[0]


func _get_reached_levels(unit_count: int) -> Array[int]:
	return unit_requirements.filter(
		func(requirement: int):
			return unit_count >= requirement
	)


func _to_string() -> String:
	return "Trait: %s" % name
