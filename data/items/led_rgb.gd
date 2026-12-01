class_name LedRGB
extends Item

enum ColorChoice {RED, GREEN, BLUE}

const TINTS := {
	ColorChoice.RED: Color(1.0, 0.45, 0.45),
	ColorChoice.GREEN: Color(0.5, 1.0, 0.55),
	ColorChoice.BLUE: Color(0.5, 0.7, 1.0),
}

@export var red_damage_percent := 0.5
@export var green_heal_percent := 0.05
@export var blue_mana_per_tick := 5
@export var tick_interval := 1.0


# Sorteia uma cor no início da batalha: tinge o robô e dá o buff correspondente.
func apply_bonus_effect(battle_unit: BattleUnit) -> void:
	var choice: ColorChoice = ColorChoice.values().pick_random()
	battle_unit.modulate = TINTS[choice]
	
	match choice:
		ColorChoice.RED:
			var value := ModifierValue.new()
			value.type = ModifierValue.Type.PERCENT_BASED
			value.percent_value = red_damage_percent
			value.source = "led_rgb_red"
			battle_unit.modifier_handler.get_modifier(Modifier.Type.UNIT_AD).add_new_value(value)
		ColorChoice.GREEN:
			_start_tick(battle_unit, _heal)
		ColorChoice.BLUE:
			_start_tick(battle_unit, _give_mana)


func _start_tick(battle_unit: BattleUnit, effect: Callable) -> void:
	var timer := Timer.new()
	timer.wait_time = tick_interval
	timer.autostart = true
	battle_unit.add_child(timer)
	timer.timeout.connect(effect.bind(battle_unit))


func _heal(battle_unit: BattleUnit) -> void:
	if not is_instance_valid(battle_unit) or battle_unit.stats.health <= 0:
		return
	
	var max_health := battle_unit.stats.get_max_health()
	var amount := maxi(1, roundi(max_health * green_heal_percent))
	battle_unit.stats.health = mini(battle_unit.stats.health + amount, max_health)


func _give_mana(battle_unit: BattleUnit) -> void:
	if not is_instance_valid(battle_unit) or battle_unit.stats.health <= 0:
		return
	
	battle_unit.stats.mana += blue_mana_per_tick
