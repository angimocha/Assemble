class_name UnitStats
extends Resource

signal health_reached_zero
signal mana_bar_filled

enum Rarity {COMMON, UNCOMMON, RARE, LEGENDARY}
enum Team {PLAYER, ENEMY}
## Como a unidade escolhe o alvo ao perseguir.
enum TargetPriority {CLOSEST, FARTHEST, LOWEST_HEALTH}

const RARITY_COLORS := {
	Rarity.COMMON: Color("124a2e"),
	Rarity.UNCOMMON: Color("1c527c"),
	Rarity.RARE: Color("ab0979"),
	Rarity.LEGENDARY: Color("ea940b"),
}

const TARGET := {
	Team.PLAYER: "enemy_units",
	Team.ENEMY: "player_units"
}

const ALLIES := {
	Team.PLAYER: "player_units",
	Team.ENEMY: "enemy_units"
}

## Spritesheet padrão (personagens). Inimigos usam os mesmos personagens.
const DEFAULT_SPRITESHEET := preload("res://assets/sprites/rogues.png")

const MAX_ATTACK_RANGE := 8
const MANA_PER_ATTACK := 10
const MOVE_ONE_TILE_SPEED := 1.0

@export var name: String

@export_category("Data")
@export var rarity: Rarity
@export var gold_cost := 1
@export_range(1, 3) var tier := 1 : set = _set_tier
@export var traits: Array[Trait]
@export var pool_count := 5

@export_category("Visuals")
@export var skin_coordinates: Vector2i
## Spritesheet do personagem. Vazio = rogues.png.
@export var spritesheet: Texture2D
## Escala do sprite em batalha (ex.: chefe maior).
@export var visual_scale := 1.0

@export_category("Battle")
@export var team: Team
@export var max_health: Array[int]
@export var max_mana: int
@export var starting_mana: int
@export var attack_damage: Array[int]
## Poder de habilidade: +1% de efeito das habilidades por ponto.
@export var ability_power: int
@export var attack_speed: float
@export var armor: int
@export var magic_resist: int
@export_range(1, MAX_ATTACK_RANGE) var attack_range: int
@export var melee_attack: PackedScene = preload("res://scenes/_effects/attack_smear_effect.tscn")
@export var ranged_attack: PackedScene
@export var ability: PackedScene
@export var auto_attack_sound: AudioStream

@export_category("Ability")
@export var ability_name: String
## Use {valor} para os valores por tier e {nome_do_parametro} para ability_params.
@export_multiline var ability_description: String
## Valor principal da habilidade por tier (dano, cura, escudo, nº de tiros...).
@export var ability_values: Array[int]
## Parâmetros secundários da habilidade (duração, raio em tiles, % etc.).
@export var ability_params: Dictionary[String, float]

@export_category("Passive")
## Identificador da passiva (ver custom_nodes/passives.gd). Vazio = sem passiva.
@export var passive_id: StringName
@export var passive_name: String
@export_multiline var passive_description: String
## Chance de crítico base (0-1).
@export var crit_chance := 0.0
## Fração do dano causado que vira cura (0-1).
@export var lifesteal := 0.0
## Multiplicador de velocidade de movimento.
@export var move_speed := 1.0
@export var target_priority: TargetPriority = TargetPriority.CLOSEST
## Não se move pelo tabuleiro (Torreta, Esteira, chefe).
@export var immobile := false
## Não pode ser empurrado/puxado e sofre metade dos atordoamentos.
@export var displacement_immune := false
## Mecânica de Superaquecimento (GDD).
@export var overheat := false
## Traço Solda Fria (GDD): pode falhar ou lançar a habilidade duas vezes.
@export var loose_connection := false
## Unidade invocada durante a batalha (não aparece na loja).
@export var is_summon := false

var health: int : set = _set_health
var mana: int : set = _set_mana


func reset_health() -> void:
	health = get_max_health()


func reset_mana() -> void:
	mana = starting_mana


func get_combined_unit_count() -> int:
	return 3 ** (tier-1)


func get_gold_value() -> int:
	return gold_cost * get_combined_unit_count()


func get_max_health() -> int:
	return max_health[tier-1]


func get_health_percentage() -> float:
	return health / float(get_max_health())


func get_attack_damage() -> int:
	return attack_damage[tier-1]


func get_time_between_attacks() -> float:
	return 1 / attack_speed


func get_spritesheet() -> Texture2D:
	return spritesheet if spritesheet else DEFAULT_SPRITESHEET


## Valor principal da habilidade no tier atual.
func get_ability_value(for_tier: int = tier) -> int:
	if ability_values.is_empty():
		return 0
	return ability_values[clampi(for_tier - 1, 0, ability_values.size() - 1)]


func get_ability_param(param: String, default: float = 0.0) -> float:
	return ability_params.get(param, default)


func get_ability_description() -> String:
	return _fill_placeholders(ability_description)


func get_passive_description() -> String:
	return _fill_placeholders(passive_description)


func get_team_collision_layer() -> int:
	return team + 1


func get_team_collision_mask() -> int:
	return 2 - team


func is_melee() -> bool:
	return attack_range == 1 or not ranged_attack


func get_role_trait() -> Trait:
	for t: Trait in traits:
		if t.is_role:
			return t
	return null


func _fill_placeholders(text: String) -> String:
	var values: PackedStringArray = []
	for value: int in ability_values:
		values.append(str(value))
	var result := text.replace("{valor}", "/".join(values))
	for key: String in ability_params:
		var number: float = ability_params[key]
		var shown := str(roundi(number)) if is_equal_approx(number, roundf(number)) else str(snappedf(number, 0.01))
		if key.ends_with("pct"):
			shown = str(roundi(number * 100))
		result = result.replace("{%s}" % key, shown)
	return result


func _set_tier(value: int) -> void:
	tier = value
	emit_changed()


func _set_health(value: int) -> void:
	health = value
	emit_changed()
	if health <= 0:
		health_reached_zero.emit()


func _set_mana(value: int) -> void:
	mana = value
	emit_changed()
	if mana >= max_mana and max_mana > 0:
		mana_bar_filled.emit()


func _to_string() -> String:
	return name
