class_name StunnedState
extends State
## Unidade atordoada/"travada": não anda, não ataca, não lança habilidade.

signal timeout

var time_left: float
var actor_unit: BattleUnit


func _init(new_actor: Node, duration: float) -> void:
	super(new_actor)
	time_left = duration


func enter() -> void:
	actor_unit = actor as BattleUnit
	actor_unit.animation_player.play("RESET")
	actor_unit.skin.rotation = 0.0


func extend(duration: float) -> void:
	time_left = maxf(time_left, duration)


func physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		timeout.emit()
