class_name Rajada
extends UnitAbility
## Torreta Sentinela — "Rajada": dispara vários tiros rápidos.


func use() -> void:
	if not is_caster_valid():
		finish()
		return
	var tween := caster.create_tween()
	for i in caster.stats.get_ability_value():
		tween.tween_callback(_shoot)
		tween.tween_interval(param("intervalo", 0.1))
	tween.tween_callback(finish)


func _shoot() -> void:
	if not is_caster_valid():
		return
	var target := Fx.closest(caster.global_position, enemies())
	if not target:
		return
	SFXPlayer.play(sound)
	var projectile := caster.ranged_attack.attack(target.global_position) as Projectile
	projectile.target = target.global_position
	projectile.hitbox.collision_layer = caster.stats.get_team_collision_layer()
	projectile.hitbox.collision_mask = caster.stats.get_team_collision_mask()
	projectile.hitbox.damage = maxi(1, roundi(caster.roll_attack_damage() * param("dano_pct", 0.8)))
	projectile.hitbox.source = caster
