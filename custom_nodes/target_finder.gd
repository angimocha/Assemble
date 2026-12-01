class_name TargetFinder
extends Node

signal targets_in_range_changed

@export var actor: BattleUnit

var target: BattleUnit
var targets_in_range: Array[BattleUnit]


func _ready() -> void:
	actor.ready.connect(
		func():
			actor.detect_range.area_entered.connect(_on_area_entered)
			actor.detect_range.area_exited.connect(_on_area_exited)
	, CONNECT_ONE_SHOT
	)


## Escolhe o alvo de acordo com a prioridade da unidade
## (mais próximo, mais distante = retaguarda, ou menor vida).
func find_target() -> void:
	var enemies := Fx.get_enemies(actor)
	if enemies.is_empty():
		target = null
		return

	match actor.stats.target_priority:
		UnitStats.TargetPriority.FARTHEST:
			target = Fx.farthest(actor.global_position, enemies)
		UnitStats.TargetPriority.LOWEST_HEALTH:
			target = Fx.lowest_health(enemies)
		_:
			target = Fx.closest(actor.global_position, enemies)


func has_target_in_range() -> bool:
	_prune()
	return not targets_in_range.is_empty()


## Remove referências a unidades já destruídas.
func _prune() -> void:
	for i in range(targets_in_range.size() - 1, -1, -1):
		if not Fx.is_alive(targets_in_range[i]):
			targets_in_range.remove_at(i)


func _on_area_entered(area: Area2D) -> void:
	if not area is BattleUnit:
		return

	targets_in_range.append(area)
	targets_in_range_changed.emit()


func _on_area_exited(area: Area2D) -> void:
	if not area is BattleUnit:
		return

	targets_in_range.erase(area)
	targets_in_range_changed.emit()
