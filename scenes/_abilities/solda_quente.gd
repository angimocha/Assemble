class_name SoldaQuente
extends UnitAbility
## Drone de Manutenção — "Solda a Quente": solda (cura) os aliados mais feridos.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var wounded := allies()
		wounded.sort_custom(func(a: BattleUnit, b: BattleUnit):
			return a.stats.get_health_percentage() < b.stats.get_health_percentage())
		if wounded.size() > 0:
			wounded[0].heal(value())
			Fx.sparks(caster, wounded[0].global_position, Fx.COLOR_ELECTRIC, 0.5, 8)
		if wounded.size() > 1:
			wounded[1].heal(value(param("segundo_pct", 0.5)))
			Fx.sparks(caster, wounded[1].global_position, Fx.COLOR_ELECTRIC, 0.5, 6)
	finish()
