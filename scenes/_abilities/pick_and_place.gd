class_name PickAndPlace
extends UnitAbility
## Braço Mecânico — "Pick-and-Place": puxa o inimigo mais frágil para perto.


func use() -> void:
	if is_caster_valid():
		var target := Fx.lowest_health(enemies(), false)
		if target:
			SFXPlayer.play(sound)
			UnitNavigation.pull_unit(target, caster)
			hit(target, value())
			if Fx.is_alive(target):
				target.stun(param("atordoamento", 1.5))
				Fx.float_text(target, target.global_position, "pego!", Fx.COLOR_INFO)
	finish()
