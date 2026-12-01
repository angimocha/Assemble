class_name TransacaoAcid
extends UnitAbility
## PostgreSQL — "Transacao ACID": golpeia ao redor, ganha armadura e se recupera.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var radius := param("raio", 1.5)
		Fx.sparks(caster, caster.global_position, Fx.COLOR_SHIELD, radius, 14)
		for enemy in Fx.in_radius(enemies(), caster.global_position, radius):
			hit(enemy, value())
		caster.status.add_timed_modifier(
			Modifier.Type.UNIT_ARMOR,
			Effects.flat(roundi(param("armadura", 5)), "transacao_acid"),
			param("duracao", 5.0)
		)
		var missing := caster.stats.get_max_health() - caster.stats.health
		caster.heal(roundi(missing * param("cura_pct", 0.15)))
	finish()
