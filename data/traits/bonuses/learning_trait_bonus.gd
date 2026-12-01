class_name LearningTraitBonus
extends TraitBonus
## Cibernética e Redes Neurais ("Aprendizado de Máquina"): cada ataque que
## acerta treina a rede e aumenta o dano (ataques e habilidades), até um limite.

## +dano por acúmulo (0.03 = +3%).
@export var damage_per_stack := 0.03
@export var max_stacks := 10


func apply_bonus(unit: BattleUnit) -> void:
	var state := {"stacks": 0}
	unit.attack_landed.connect(_on_attack_landed.bind(unit, state))


func _on_attack_landed(_target: Variant, unit: BattleUnit, state: Dictionary) -> void:
	if state.stacks >= max_stacks or not Fx.is_alive(unit):
		return
	state.stacks += 1
	unit.status.bonus_damage_pct += damage_per_stack
	if state.stacks == max_stacks:
		Fx.float_text(unit, unit.global_position, "modelo treinado!", Fx.COLOR_CRYPTO)
