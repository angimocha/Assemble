class_name AutoAttackState
extends State

signal target_left_range
signal target_died

var actor_unit: BattleUnit
var as_modifier: Modifier
var target: BattleUnit
## false depois que o estado sai (golpes atrasados não disparam sinais do estado).
var active := true


func _init(new_actor: Node, current_target: BattleUnit) -> void:
	super(new_actor)
	target = current_target


func enter() -> void:
	actor_unit = actor as BattleUnit
	as_modifier = actor_unit.modifier_handler.get_modifier(Modifier.Type.UNIT_ATKSPEED)
	as_modifier.changed.connect(_setup_attack_timer)
	actor_unit.detect_range.area_exited.connect(_on_detect_range_exited)
	actor_unit.attack_timer.timeout.connect(_attack)
	_setup_attack_timer()
	actor_unit.animation_player.play("RESET")


func exit() -> void:
	active = false
	if as_modifier.changed.is_connected(_setup_attack_timer):
		as_modifier.changed.disconnect(_setup_attack_timer)
	actor_unit.detect_range.area_exited.disconnect(_on_detect_range_exited)
	actor_unit.attack_timer.stop()
	actor_unit.attack_timer.timeout.disconnect(_attack)


func _setup_attack_timer() -> void:
	# Mudar wait_time com o timer rodando vale a partir do próximo ciclo,
	# então buffs/debuffs de vel. de ataque não "zeram" o ataque atual.
	actor_unit.attack_timer.wait_time = actor_unit.get_time_between_attacks()
	if actor_unit.attack_timer.is_stopped():
		actor_unit.attack_timer.start()


func _attack() -> void:
	if not active:
		return
	if not Fx.is_alive(target):
		target_died.emit.call_deferred()
		return

	actor_unit.flip_sprite.flip_sprite_towards(target.global_position)
	actor_unit.animation_player.play("attack")
	SFXPlayer.play(actor_unit.stats.auto_attack_sound)
	var damage := actor_unit.roll_attack_damage()

	if actor_unit.stats.is_melee():
		var hitbox := actor_unit.melee_attack.attack(target.global_position) as HitBox
		hitbox.damage = damage
		hitbox.source = actor_unit
		hitbox.collision_layer = actor_unit.stats.get_team_collision_layer()
		hitbox.collision_mask = actor_unit.stats.get_team_collision_mask()
		var on_hit := _on_attack_hit.unbind(1)
		if actor_unit.animation_player.animation_finished.is_connected(on_hit):
			# Vel. de ataque altíssima: o golpe anterior ainda não terminou a animação.
			_on_attack_hit()
		else:
			actor_unit.animation_player.animation_finished.connect(on_hit, CONNECT_ONE_SHOT)
	else:
		var projectile := actor_unit.ranged_attack.attack(target.global_position) as Projectile
		projectile.target = target.global_position
		projectile.hitbox.collision_layer = actor_unit.stats.get_team_collision_layer()
		projectile.hitbox.collision_mask = actor_unit.stats.get_team_collision_mask()
		projectile.hitbox.damage = damage
		projectile.hitbox.source = actor_unit
		projectile.hitbox.hit.connect(_on_attack_hit)


func _on_attack_hit() -> void:
	if not Fx.is_alive(actor_unit):
		return
	actor_unit.gain_mana(UnitStats.MANA_PER_ATTACK)
	if Fx.is_alive(target):
		actor_unit.attack_landed.emit(target)
	if active and not Fx.is_alive(target):
		target_died.emit()


func _on_detect_range_exited(area: Area2D) -> void:
	if area is BattleUnit and area == target:
		target_left_range.emit()
