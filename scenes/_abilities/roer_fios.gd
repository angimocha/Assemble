class_name RoerFios
extends UnitAbility
## Robô K9 — "Roer os Fios": morde o alvo, reduz a armadura dele e causa um
## Curto-Circuito ao redor (dano + inimigos travam).


func use() -> void:
	if is_caster_valid():
		var target := current_target()
		if target:
			SFXPlayer.play(sound)
			target.status.add_armor_shred(roundi(param("reducao", 2)))
			Fx.short_circuit(caster, target.global_position, param("raio", 1.5), value())
	finish()
