class_name UnitAI
extends Node

@export var debug_label: Label
@export var enabled: bool: set = _set_enabled
@export var actor: BattleUnit

var fsm: FiniteStateMachine


func _ready() -> void:
	fsm = FiniteStateMachine.new()
	fsm.state_changed.connect(
		func(new_state: State):
			if not debug_label or not new_state:
				return
			debug_label.text = new_state.get_script().get_global_name()
	)


func _set_enabled(value: bool) -> void:
	if enabled == value:
		return
	enabled = value

	if not actor:
		return

	if enabled:
		actor.stats.mana_bar_filled.connect(_on_mana_bar_filled)
		_start_chasing()
	else:
		fsm.change_state(null)
		if actor.stats.mana_bar_filled.is_connected(_on_mana_bar_filled):
			actor.stats.mana_bar_filled.disconnect(_on_mana_bar_filled)


func _physics_process(delta: float) -> void:
	if not enabled or not fsm.state:
		return

	fsm.state.physics_process(delta)


func _process(delta: float) -> void:
	if not enabled or not fsm.state:
		return

	fsm.state.process(delta)


func is_stunned() -> bool:
	return fsm.state is StunnedState


func is_casting() -> bool:
	return fsm.state is CastState


## Atordoa a unidade (perde ataques/movimento) por `duration` segundos.
func stun(duration: float) -> void:
	if not enabled:
		return
	if fsm.state is StunnedState:
		(fsm.state as StunnedState).extend(duration)
		return
	var stunned := StunnedState.new(actor, duration)
	stunned.timeout.connect(_on_stun_finished, CONNECT_ONE_SHOT)
	fsm.change_state(stunned)


func clear_stun() -> void:
	if fsm.state is StunnedState:
		_on_stun_finished()


## Interrompe a ação atual (usado ao empurrar/puxar a unidade).
## A unidade volta a perseguir logo em seguida.
func interrupt() -> void:
	if not enabled or fsm.state is StunnedState or fsm.state is CastState:
		return
	stun(0.25)


func _start_chasing() -> void:
	if not enabled:
		return
	if _mana_is_full():
		# Adiado (pode estar dentro de um callback de física); a perseguição
		# começa agora e o lançamento a substitui no próximo frame.
		_start_cast.call_deferred()
	var chase_state := ChaseState.new(actor)
	chase_state.stuck.connect(_on_chase_state_stuck, CONNECT_ONE_SHOT)
	chase_state.target_reached.connect(_on_chase_state_target_reached, CONNECT_ONE_SHOT)
	fsm.change_state(chase_state)

	chase_state.chase()


func _mana_is_full() -> bool:
	return actor.stats.max_mana > 0 and actor.stats.mana >= actor.stats.max_mana


func _on_chase_state_stuck() -> void:
	var stuck_state := StuckState.new(actor)
	stuck_state.timeout.connect(_start_chasing, CONNECT_ONE_SHOT)
	fsm.change_state(stuck_state)


func _on_chase_state_target_reached(target: BattleUnit) -> void:
	var aa_state := AutoAttackState.new(actor, target)
	aa_state.target_died.connect(_start_chasing, CONNECT_ONE_SHOT)
	aa_state.target_left_range.connect(_start_chasing, CONNECT_ONE_SHOT)
	fsm.change_state(aa_state)


func _on_mana_bar_filled() -> void:
	# Adiado: a mana costuma encher dentro de callbacks de física (golpes).
	_start_cast.call_deferred()


func _start_cast() -> void:
	if not enabled or is_stunned() or is_casting() or not _mana_is_full():
		return
	var cast_state := CastState.new(actor)
	cast_state.ability_cast_finished.connect(_on_cast_finished, CONNECT_ONE_SHOT)
	fsm.change_state(cast_state)


func _on_cast_finished() -> void:
	actor.ability_finished.emit()
	_start_chasing()


func _on_stun_finished() -> void:
	if not enabled:
		return
	_start_chasing()
