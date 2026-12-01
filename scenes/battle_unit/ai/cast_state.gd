class_name CastState
extends State

signal ability_cast_finished

var actor_unit: BattleUnit
var ability: UnitAbility
## Lançamentos que ainda faltam (Solda Fria pode dar um segundo lançamento).
var casts_left := 1
var _finished := false


func enter() -> void:
	actor_unit = actor as BattleUnit
	actor_unit.stats.mana = 0

	if not actor_unit.stats.ability:
		_finish.call_deferred()
		return

	if actor_unit.stats.loose_connection:
		var roll := randf()
		if roll < Balance.cfg.loose_connection_fail_chance:
			Fx.float_text(actor_unit, actor_unit.global_position, "solda fria: falhou!", Fx.COLOR_HEAT)
			Fx.sparks(actor_unit, actor_unit.global_position, Fx.COLOR_HEAT, 0.6, 6)
			_finish.call_deferred()
			return
		elif roll < Balance.cfg.loose_connection_fail_chance + Balance.cfg.loose_connection_double_chance:
			Fx.float_text(actor_unit, actor_unit.global_position, "solda fria: x2!", Fx.COLOR_ELECTRIC)
			casts_left = 2

	_cast()


func exit() -> void:
	_finished = true
	if is_instance_valid(ability):
		ability.queue_free()


func _cast() -> void:
	casts_left -= 1
	actor_unit.animation_player.play("cast")
	ability = actor_unit.ability_spawner.spawn_scene(actor_unit.get_tree().root) as UnitAbility
	ability.caster = actor_unit
	ability.global_position = actor_unit.global_position
	ability.ability_cast_finished.connect(_on_ability_cast_finished, CONNECT_ONE_SHOT)
	ability.use.call_deferred()


func _on_ability_cast_finished() -> void:
	if _finished:
		return
	if casts_left > 0 and Fx.is_alive(actor_unit):
		if is_instance_valid(ability):
			ability.queue_free()
		_cast.call_deferred()
		return
	_finish()


func _finish() -> void:
	if _finished:
		return
	ability_cast_finished.emit()
