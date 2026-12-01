class_name DiscoGiratorio
extends UnitAbility
## Serra Circular — "Disco Giratório": corta todos os inimigos ao redor.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var radius := param("raio", 1.5)
		Fx.sparks(caster, caster.global_position, Fx.COLOR_DAMAGE, radius, 16)
		for enemy in Fx.in_radius(enemies(), caster.global_position, radius):
			hit(enemy, value())
	finish()
