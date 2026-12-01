class_name CurvaFechada
extends UnitAbility
## Seguidor de Linha — "Curva Fechada": dois golpes rápidos no alvo.


func use() -> void:
	if not is_caster_valid():
		finish()
		return
	var target := current_target()
	if not target:
		finish()
		return
	SFXPlayer.play(sound)
	var tween := caster.create_tween()
	tween.tween_callback(_hit.bind(target))
	tween.tween_interval(param("intervalo", 0.2))
	tween.tween_callback(_hit.bind(target))
	tween.tween_callback(finish)


func _hit(target: Variant) -> void:
	if is_caster_valid() and Fx.is_alive(target):
		hit(target, value())
		Fx.sparks(caster, target.global_position, Fx.COLOR_DAMAGE, 0.4, 5)
