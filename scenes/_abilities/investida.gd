class_name Investida
extends UnitAbility
## Fedora — "Investida": golpe que empurra e atordoa o alvo.


func use() -> void:
	if is_caster_valid():
		var target := current_target()
		if target:
			SFXPlayer.play(sound)
			Fx.sparks(caster, target.global_position, Fx.COLOR_DAMAGE, 0.6, 8)
			hit(target, value())
			if Fx.is_alive(target):
				UnitNavigation.push_unit(target, caster.global_position, roundi(param("empurrao", 2)))
				target.stun(param("atordoamento", 1.0))
	finish()
