class_name ScriptRapido
extends UnitAbility
## Python — "Script Rápido": ganha {valor}% de vel. de ataque por {duracao}s.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		caster.status.add_attack_speed_buff(value() / 100.0, param("duracao", 4.0), "script_rapido")
		Fx.sparks(caster, caster.global_position, Fx.COLOR_ELECTRIC, 0.8, 8)
		Fx.float_text(caster, caster.global_position, "import speed", Fx.COLOR_ELECTRIC)
	finish()
