class_name FluxoProducao
extends UnitAbility
## Esteira Rolante — "Fluxo de Produção": empurra os inimigos das linhas
## próximas de volta e causa dano.


func use() -> void:
	if is_caster_valid():
		SFXPlayer.play(sound)
		var my_row := UnitNavigation.get_unit_tile(caster).y
		var rows := roundi(param("linhas", 1))
		var push := roundi(param("empurrao", 1))
		for enemy in enemies():
			var row := UnitNavigation.get_unit_tile(enemy).y
			if absi(row - my_row) > rows:
				continue
			hit(enemy, value())
			if Fx.is_alive(enemy):
				# Empurra na horizontal, para longe do lado da Esteira.
				var from := Vector2(caster.global_position.x, enemy.global_position.y)
				UnitNavigation.push_unit(enemy, from, push)
				Fx.sparks(caster, enemy.global_position, Fx.COLOR_INFO, 0.5, 5)
	finish()
