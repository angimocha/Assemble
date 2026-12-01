class_name SumoSwing
extends UnitAbility
## Robô Sumô — "Empurrao de Borda": golpe giratório que empurra o alvo para
## fora da formação.

## Usado só se a unidade não tiver ability_values definidos.
@export var base_damage_per_tier: Array[int]

@onready var hit_box: HitBox = $HitBox
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func use() -> void:
	if not is_caster_valid():
		finish()
		return
	var amount := value()
	if caster.stats.ability_values.is_empty() and not base_damage_per_tier.is_empty():
		amount = base_damage_per_tier[caster.stats.tier-1]
	hit_box.damage = amount
	hit_box.source = caster
	hit_box.collision_layer = caster.stats.get_team_collision_layer()
	hit_box.collision_mask = caster.stats.get_team_collision_mask()

	var target := current_target()
	if target:
		UnitNavigation.push_unit(target, caster.global_position, roundi(param("empurrao", 2)))

	SFXPlayer.play(sound)
	animation_player.play("swing")
	animation_player.animation_finished.connect(
		func(_anim_name: String) -> void:
			finish()
	, CONNECT_ONE_SHOT)
