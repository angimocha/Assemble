class_name LaserBarrage
extends UnitAbility
## Drone FPV — "Laser Barrage": dispara tiros extras em inimigos aleatórios e
## marca os alvos para os aliados (+chance de crítico por alguns segundos).

## Usado só se a unidade não tiver ability_values definidos.
@export var extra_shots_per_tier: Array[int]
@export var time_between_extra_shots: float


func use() -> void:
	if not is_caster_valid():
		finish()
		return
	var shots := caster.stats.get_ability_value()
	if shots <= 0 and not extra_shots_per_tier.is_empty():
		shots = extra_shots_per_tier[caster.stats.tier-1]
	_buff_allies_crit()
	var interval := param("intervalo", time_between_extra_shots if time_between_extra_shots > 0 else 0.15)
	var tween := caster.create_tween()

	for _i in shots:
		tween.tween_interval(interval)
		tween.tween_callback(_spawn_extra_projectile)

	tween.tween_callback(finish)


## "Mira assistida": aumenta a chance de crítico de todos os aliados.
func _buff_allies_crit() -> void:
	var bonus := param("critico_pct", 0.0)
	var duration := param("duracao", 4.0)
	if bonus <= 0.0:
		return
	for ally in allies():
		ally.status.add_crit_buff(bonus, duration)
	Fx.float_text(caster, caster.global_position, "mira assistida", Fx.COLOR_ELECTRIC)


func _spawn_extra_projectile() -> void:
	if not is_caster_valid():
		return
	var valid_enemies := enemies()
	if valid_enemies.is_empty():
		return

	SFXPlayer.play(sound)
	var enemy: BattleUnit = valid_enemies.pick_random()
	var projectile := caster.ranged_attack.attack(enemy.global_position) as Projectile
	projectile.target = enemy.global_position
	projectile.hitbox.collision_layer = caster.stats.get_team_collision_layer()
	projectile.hitbox.collision_mask = caster.stats.get_team_collision_mask()
	projectile.hitbox.damage = caster.roll_attack_damage()
	projectile.hitbox.source = caster
