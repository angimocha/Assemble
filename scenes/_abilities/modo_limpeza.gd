class_name ModoLimpeza
extends UnitAbility
## Roomba — "Modo Limpeza": rebate inimigos colados e limpa debuffs dos aliados.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var pos := caster.global_position
		Fx.sparks(caster, pos, Fx.COLOR_SHIELD, 1.5, 12)
		for enemy in Fx.in_radius(enemies(), pos, 1.5):
			hit(enemy, value())
			if Fx.is_alive(enemy):
				UnitNavigation.push_unit(enemy, pos, roundi(param("empurrao", 1)))
		for ally in Fx.in_radius(allies(), pos, param("raio", 2.5)):
			ally.status.cleanse()
		Fx.float_text(caster, pos, "limpo!", Fx.COLOR_SHIELD)
	finish()
