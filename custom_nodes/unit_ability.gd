class_name UnitAbility
extends Node2D
## Base das habilidades. O valor principal vem de UnitStats.ability_values
## (por tier) e os parâmetros de UnitStats.ability_params — edite nos .tres
## das unidades. Dano de habilidade ignora armadura.

signal ability_cast_finished

@export var caster: BattleUnit
@export var sound: AudioStream


func _ready() -> void:
	add_to_group("unit_abilities")


func use() -> void:
	SFXPlayer.play(sound)
	ability_cast_finished.emit()


# ------------------------------------------------------------ atalhos

func is_caster_valid() -> bool:
	return Fx.is_alive(caster)


## Valor principal (tier atual) escalado por poder de habilidade.
func value(multiplier := 1.0) -> int:
	return caster.get_scaled_ability_value(multiplier)


func param(param_name: String, default: float = 0.0) -> float:
	return caster.stats.get_ability_param(param_name, default)


func enemies() -> Array[BattleUnit]:
	return Fx.get_enemies(caster)


func allies(include_self := true) -> Array[BattleUnit]:
	return Fx.get_allies(caster, include_self)


## Alvo atual do lançador, ou o inimigo mais próximo.
func current_target() -> BattleUnit:
	var target := caster.target_finder.target
	if Fx.is_alive(target):
		return target
	return Fx.closest(caster.global_position, enemies())


func hit(target: BattleUnit, amount: int) -> void:
	if Fx.is_alive(target):
		target.take_damage(amount, caster, true)


func finish() -> void:
	ability_cast_finished.emit()
