class_name Impressao3D
extends UnitAbility
## Impressora 3D — "Impressao": escudo nos aliados mais feridos e imprime um mini-drone.

@export var summon_stats: UnitStats


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var wounded := allies()
		wounded.sort_custom(func(a: BattleUnit, b: BattleUnit):
			return a.stats.get_health_percentage() < b.stats.get_health_percentage())
		for i in mini(roundi(param("alvos", 2)), wounded.size()):
			wounded[i].add_shield(value(), param("duracao", 5.0))
		var handler := BattleHandler.get_instance(caster)
		if handler and summon_stats:
			handler.spawn_summon(summon_stats, caster.stats.team, caster, caster.stats.tier)
	finish()
