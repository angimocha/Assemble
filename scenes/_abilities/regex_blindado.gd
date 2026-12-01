class_name RegexBlindado
extends UnitAbility
## Perl — "Regex Blindado": escudo de {valor} por {duracao}s.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		caster.add_shield(value(), param("duracao", 4.0))
		Fx.sparks(caster, caster.global_position, Fx.COLOR_SHIELD, 0.8, 10)
	finish()
