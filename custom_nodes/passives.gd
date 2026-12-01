class_name Passives
extends RefCounted
## Passivas dos personagens, ligadas pelo campo UnitStats.passive_id.
## Os números vêm de UnitStats.ability_params (chaves "passiva_...").


static func setup(unit: BattleUnit) -> void:
	match unit.stats.passive_id:
		&"zen_python":
			_zen_python(unit)
		&"corcova":
			_corcova(unit)
		&"rollback":
			_rollback(unit)
		&"linha_reta":
			var delay := unit.stats.get_ability_param("passiva_atraso", 2.5)
			var landing_stun := unit.stats.get_ability_param("passiva_atordoamento", 0.6)
			unit.get_tree().create_timer(delay, false).timeout.connect(
				jump_to_backline.bind(unit, landing_stun))
		&"roer_fios":
			unit.attack_landed.connect(func(target: BattleUnit):
				if Fx.is_alive(target):
					target.status.add_armor_shred(1))
		&"serra_cleave":
			_serra(unit)
		&"boss_ransomware":
			unit.add_child(BossRansomware.new(unit))


## Python: +X% vel. de ataque para cada aliado de custo 1 ("simples") adjacente.
static func _zen_python(unit: BattleUnit) -> void:
	var my_tile := UnitNavigation.get_unit_tile(unit)
	var count := 0
	for ally in Fx.get_allies(unit, false):
		var tile := UnitNavigation.get_unit_tile(ally)
		if maxi(absi(tile.x - my_tile.x), absi(tile.y - my_tile.y)) == 1 and ally.stats.gold_cost == 1:
			count += 1
	if count > 0:
		var pct := unit.stats.get_ability_param("passiva_pct", 0.1) * count
		Effects.add(unit, Modifier.Type.UNIT_ATKSPEED, Effects.percent(pct, "zen_python"))
		Fx.float_text(unit, unit.global_position, "zen x%s" % count, Fx.COLOR_ELECTRIC)


## Perl: +X% de vida máxima por item equipado.
static func _corcova(unit: BattleUnit) -> void:
	var items := unit.item_handler.equipped_items.filter(func(i): return i != null).size()
	if items > 0:
		Effects.add_max_health_percent(unit, unit.stats.get_ability_param("passiva_vida_pct", 0.15) * items)


## PostgreSQL: na primeira vez que cairia abaixo do limite (ou morreria),
## restaura parte da vida ("ROLLBACK").
static func _rollback(unit: BattleUnit) -> void:
	var state := {"used": false}
	var threshold := unit.stats.get_ability_param("passiva_limite_pct", 0.25)
	var restore := unit.stats.get_ability_param("passiva_restaura_pct", 0.4)
	var do_rollback := func() -> bool:
		if state.used or not is_instance_valid(unit):
			return false
		state.used = true
		var target_hp := roundi(unit.stats.get_max_health() * restore)
		unit.stats.health = maxi(unit.stats.health, target_hp)
		Fx.float_text(unit, unit.global_position, "ROLLBACK!", Fx.COLOR_SHIELD)
		Fx.sparks(unit, unit.global_position, Fx.COLOR_SHIELD, 1.0, 12)
		return true
	unit.status.death_savers.append(do_rollback)
	unit.status.on_low_health(threshold, do_rollback)


## Serra Circular: dano em área ao redor do alvo (cleave) e, a cada abate,
## mais velocidade de ataque e de movimento.
static func _serra(unit: BattleUnit) -> void:
	var cleave_pct := unit.stats.get_ability_param("passiva_cleave_pct", 0.4)
	unit.attack_landed.connect(func(target: BattleUnit):
		if not Fx.is_alive(unit) or not is_instance_valid(target):
			return
		var amount := maxi(1, roundi(unit.stats.get_attack_damage() * cleave_pct))
		for enemy in Fx.in_radius(Fx.get_enemies(unit), target.global_position, 1.2):
			if enemy != target:
				enemy.take_damage(amount, unit))
	var stacks := {"n": 0}
	unit.killed_enemy.connect(func(_target: BattleUnit):
		if not is_instance_valid(unit):
			return
		stacks.n += 1
		var pct: float = unit.stats.get_ability_param("passiva_abate_pct", 0.15) * stacks.n
		Effects.add(unit, Modifier.Type.UNIT_ATKSPEED, Effects.percent(pct, "serra_abates"))
		unit.move_speed_bonus += unit.stats.get_ability_param("passiva_movimento_pct", 0.2)
		Fx.float_text(unit, unit.global_position, "acelerou!", Fx.COLOR_HEAT))


## Salta para um tile livre perto do inimigo mais distante (retaguarda).
static func jump_to_backline(unit: Variant, landing_stun := 0.0) -> void:
	if not Fx.is_alive(unit) or not unit.unit_ai.enabled:
		return
	var target := Fx.farthest(unit.global_position, Fx.get_enemies(unit))
	if not target:
		return
	var target_tile := UnitNavigation.get_unit_tile(target)
	# Prefere o lado de trás do alvo (do ponto de vista de quem salta).
	var behind := target_tile + (Vector2i.RIGHT if unit.stats.team == UnitStats.Team.PLAYER else Vector2i.LEFT)
	var tile := UnitNavigation.find_free_tile_near(target_tile, 2, behind)
	if tile == Vector2i(-1, -1):
		return
	if UnitNavigation.move_unit_to_tile(unit, tile, 0.35, true):
		Fx.float_text(unit, unit.global_position, "retaguarda!", Fx.COLOR_INFO)
		if landing_stun > 0.0:
			unit.unit_ai.stun(landing_stun)
