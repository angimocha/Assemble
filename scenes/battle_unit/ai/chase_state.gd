class_name ChaseState
extends State

signal target_reached(target: BattleUnit)
signal stuck

var actor_unit: BattleUnit
var tween: Tween
var _moving_to := Vector2.ZERO


func enter() -> void:
	actor_unit = actor as BattleUnit

	if _has_target_in_range():
		_end_chase.call_deferred()
	else:
		actor_unit.target_finder.find_target()
		actor_unit.target_finder.targets_in_range_changed.connect(_on_targets_in_range_changed)


func exit() -> void:
	if tween:
		# Se a perseguição foi interrompida no meio do passo, a unidade
		# termina no tile que já tinha reservado no grid.
		if tween.is_running():
			actor_unit.global_position = _moving_to
		tween.kill()
		tween = null

	if actor_unit.target_finder.targets_in_range_changed.is_connected(_on_targets_in_range_changed):
		actor_unit.target_finder.targets_in_range_changed.disconnect(_on_targets_in_range_changed)


func chase() -> void:
	if tween and tween.is_running():
		return

	if _has_target_in_range():
		return

	actor_unit.target_finder.find_target()
	var target := actor_unit.target_finder.target
	if not Fx.is_alive(target):
		stuck.emit()
		return

	# Unidades imóveis (Torreta, Esteira, chefe) só esperam alguém entrar no alcance.
	# (Se todo o time restante for imóvel, eles andam para a luta não travar.)
	if actor_unit.stats.immobile and not Fx.get_allies(actor_unit).all(
			func(u: BattleUnit) -> bool: return u.stats.immobile):
		stuck.emit()
		return

	var new_pos: Vector2 = UnitNavigation.get_next_position(actor_unit, target)

	# nowhere to go this frame so either the unit is stuck or in range
	if new_pos == Vector2(-1, -1):
		# we might already have a new target if a unit died or something?
		if _has_target_in_range():
			_end_chase.call_deferred()
		else:
			actor_unit.animation_player.play("RESET")
			stuck.emit()
		return

	_moving_to = new_pos
	actor_unit.flip_sprite.flip_sprite_towards(new_pos)
	tween = actor_unit.create_tween()
	tween.tween_callback(actor_unit.animation_player.play.bind("move"))
	tween.tween_property(actor_unit, "global_position", new_pos, actor_unit.get_move_time())
	tween.finished.connect(_on_tween_finished)


func _end_chase() -> void:
	var finder := actor_unit.target_finder
	var valid: Array = []
	for candidate in finder.targets_in_range:
		if Fx.is_alive(candidate):
			valid.append(candidate)
	if valid.is_empty():
		stuck.emit()
		return
	# Prefere o alvo escolhido (prioridade) se ele já estiver no alcance.
	var preferred: Variant = finder.target
	var target: BattleUnit = preferred if Fx.is_alive(preferred) and valid.has(preferred) else valid[0]
	target_reached.emit(target)


func _has_target_in_range() -> bool:
	return actor_unit.target_finder.has_target_in_range()


func _on_targets_in_range_changed() -> void:
	if not tween and _has_target_in_range():
		_end_chase.call_deferred()


func _on_tween_finished() -> void:
	tween.kill()
	tween = null
	if _has_target_in_range():
		_end_chase.call_deferred()
	else:
		chase()
