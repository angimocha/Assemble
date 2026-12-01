class_name Copyleft
extends UnitAbility
## GNU — "Copyleft": cura {valor} aliados próximos e dá vel. de ataque.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var radius := param("raio", 2.0)
		Fx.sparks(caster, caster.global_position, Fx.COLOR_HEAL, radius, 14)
		for ally in Fx.in_radius(allies(), caster.global_position, radius):
			ally.heal(value())
			ally.status.add_attack_speed_buff(param("vel_ataque_pct", 0.3), param("duracao", 4.0), "copyleft")
	finish()
