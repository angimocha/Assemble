class_name Capacitor
extends EffectItem

@export var discharge_damage := 8
@export var discharge_color := Color(1.0, 0.95, 0.35)
@export var sound: AudioStream


# Acumula energia durante o combate e solta uma descarga no 1º ataque básico.
func apply_bonus_effect(battle_unit: BattleUnit) -> void:
	battle_unit.attack_timer.timeout.connect(_discharge.bind(battle_unit), CONNECT_ONE_SHOT)


func _discharge(battle_unit: BattleUnit) -> void:
	if not is_instance_valid(battle_unit):
		return
	
	var attack_state := battle_unit.unit_ai.fsm.state as AutoAttackState
	if not attack_state or not is_instance_valid(attack_state.target):
		return
	
	var target := attack_state.target
	target.take_damage(discharge_damage, battle_unit, true)
	
	if sound:
		SFXPlayer.play(sound)
	
	if is_instance_valid(target):
		target.skin.modulate = discharge_color
		var tween := target.create_tween()
		tween.tween_property(target.skin, "modulate", Color.WHITE, 0.35)
