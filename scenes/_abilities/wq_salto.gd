class_name WqSalto
extends UnitAbility
## Vim — ":wq!": salta até o inimigo com menos vida e o golpeia.


func use() -> void:
	if not is_caster_valid():
		finish()
		return
	var target := Fx.lowest_health(enemies())
	if not target:
		finish()
		return
	SFXPlayer.play(sound)
	var target_tile := UnitNavigation.get_unit_tile(target)
	var tile := UnitNavigation.find_free_tile_near(target_tile, 2, target_tile)
	if tile != Vector2i(-1, -1):
		UnitNavigation.move_unit_to_tile(caster, tile, 0.15, true)
	Fx.float_text(caster, caster.global_position, ":wq!", Fx.COLOR_CRYPTO)
	var tween := caster.create_tween()
	tween.tween_interval(0.18)
	tween.tween_callback(_strike.bind(target))


func _strike(target: Variant) -> void:
	if is_caster_valid() and Fx.is_alive(target):
		var amount := value()
		hit(target, amount)
		caster.heal(roundi(amount * param("cura_pct", 0.5)))
		Fx.sparks(caster, target.global_position, Fx.COLOR_CRYPTO, 0.6, 8)
	finish()
