class_name Pistao
extends UnitAbility
## Martelo Pneumático — "Pistão": golpe devastador que atordoa e empurra.


func use() -> void:
	if is_caster_valid():
		var target := current_target()
		if target:
			SFXPlayer.play(sound)
			Fx.sparks(caster, target.global_position, Fx.COLOR_DAMAGE, 0.8, 12)
			hit(target, value())
			if Fx.is_alive(target):
				target.stun(param("atordoamento", 1.5))
				UnitNavigation.push_unit(target, caster.global_position, roundi(param("empurrao", 1)))
	finish()
