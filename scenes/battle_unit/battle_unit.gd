class_name BattleUnit
extends Area2D

## Emitido quando um ataque básico acerta (ou a animação corpo a corpo termina).
signal attack_landed(target: BattleUnit)
## Emitido ao receber dano (após armadura e escudo).
signal took_damage(amount: int, source: Node)
## Emitido quando esta unidade dá o golpe final em um inimigo.
signal killed_enemy(target: BattleUnit)
## Emitido ao terminar de lançar a habilidade.
signal ability_finished

const ENEMY_HEALTH_COLOR := Color("e83b3b")

@export var stats: UnitStats: set = _set_stats

@onready var skin: PackedSprite2D = $Skin
@onready var detect_range: DetectRange = $DetectRange
@onready var hurt_box: HurtBox = $HurtBox
@onready var health_bar := $HealthBar
@onready var mana_bar := $ManaBar
@onready var tier_icon: TierIcon = $TierIcon
@onready var ability_spawner: SceneSpawner = $AbilitySpawner
@onready var attack_timer: Timer = $AttackTimer
@onready var flip_sprite: FlipSprite = $FlipSprite
@onready var item_handler: ItemHandler = $ItemHandler
@onready var melee_attack: Attack = $MeleeAttack
@onready var modifier_handler: ModifierHandler = $ModifierHandler
@onready var ranged_attack: Attack = $RangedAttack
@onready var target_finder: TargetFinder = $TargetFinder
@onready var unit_ai: UnitAI = $UnitAI
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var status: StatusHandler
## Bônus de velocidade de movimento (0.3 = +30%).
var move_speed_bonus := 0.0
var battle_started := false


func _ready() -> void:
	status = StatusHandler.new(self)
	add_child(status)
	hurt_box.hurt.connect(_on_hurt)
	status.shield_changed.connect(_on_shield_changed)


func _set_stats(value: UnitStats) -> void:
	stats = value

	if not stats or not is_instance_valid(tier_icon):
		return

	stats = value.duplicate()
	collision_layer = stats.get_team_collision_layer()
	hurt_box.collision_layer = stats.get_team_collision_layer()
	hurt_box.collision_mask = stats.get_team_collision_mask()

	skin.texture = stats.get_spritesheet()
	skin.coordinates = stats.skin_coordinates
	skin.flip_h = stats.team == stats.Team.PLAYER
	skin.scale = Vector2.ONE * stats.visual_scale

	ability_spawner.scene = stats.ability
	melee_attack.spawner.scene = stats.melee_attack
	ranged_attack.spawner.scene = stats.ranged_attack

	detect_range.stats = stats
	tier_icon.stats = stats
	health_bar.stats = stats
	mana_bar.stats = stats
	_apply_team_colors()
	stats.health_reached_zero.connect(queue_free)


## Deixa claro de que lado a unidade está: aro no chão + barra de vida
## verde (seu time) ou vermelha (inimigo).
func _apply_team_colors() -> void:
	var marker := get_node_or_null("TeamMarker") as TeamMarker
	if not marker:
		marker = TeamMarker.new()
		marker.name = "TeamMarker"
		add_child(marker)
		move_child(marker, 0) # desenha antes (embaixo) do sprite
	marker.setup(stats.team, stats.visual_scale)

	if stats.team == UnitStats.Team.ENEMY:
		var fill := (health_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate() as StyleBoxFlat
		fill.bg_color = ENEMY_HEALTH_COLOR
		health_bar.add_theme_stylebox_override("fill", fill)


## Chamado pelo BattleHandler logo antes de ligar a IA.
func start_battle() -> void:
	if battle_started:
		return
	battle_started = true
	if stats.overheat:
		add_overheat()
	Passives.setup(self)


func add_overheat() -> void:
	if get_node_or_null("Overheat"):
		return
	var overheat := Overheat.new(self)
	add_child(overheat)


# ------------------------------------------------------------ atributos efetivos

func get_armor() -> int:
	var armor := roundi(modifier_handler.get_modified_value(stats.armor, Modifier.Type.UNIT_ARMOR))
	return armor - status.get_armor_reduction()


## Multiplicador de velocidade de ataque (1.0 = normal).
func get_attack_speed_multiplier() -> float:
	return maxf(0.2, modifier_handler.get_modified_value(1.0, Modifier.Type.UNIT_ATKSPEED))


func get_time_between_attacks() -> float:
	return 1.0 / (stats.attack_speed * get_attack_speed_multiplier())


func get_ability_power() -> float:
	return modifier_handler.get_modified_value(stats.ability_power, Modifier.Type.UNIT_AP)


## Valor da habilidade no tier atual, escalado pelo poder de habilidade.
func get_scaled_ability_value(multiplier := 1.0) -> int:
	var value := stats.get_ability_value() * multiplier
	return roundi(value * (1.0 + get_ability_power() / 100.0) * (1.0 + status.bonus_damage_pct))


func get_crit_chance() -> float:
	return clampf(stats.crit_chance + status.bonus_crit_chance, 0.0, 1.0)


func get_lifesteal() -> float:
	return stats.lifesteal + status.bonus_lifesteal


func get_move_time() -> float:
	return UnitStats.MOVE_ONE_TILE_SPEED / maxf(0.2, stats.move_speed * (1.0 + move_speed_bonus))


## Dano de um ataque básico, já com bônus e rolagem de crítico.
func roll_attack_damage() -> int:
	var damage := modifier_handler.get_modified_value(stats.get_attack_damage(), Modifier.Type.UNIT_AD)
	damage *= 1.0 + status.bonus_damage_pct
	if randf() < get_crit_chance():
		damage *= Balance.cfg.crit_multiplier + status.bonus_crit_damage
		Fx.float_text(self, global_position, "critico!", Fx.COLOR_HEAT)
	return maxi(1, roundi(damage))


# ------------------------------------------------------------ combate

## Aplica dano a esta unidade. Retorna o dano efetivo à vida.
func take_damage(amount: int, source: Variant = null, ignore_armor := false) -> int:
	if not is_instance_valid(source):
		source = null
	if not Fx.is_alive(self) or amount <= 0:
		return 0
	var damage := amount
	if not ignore_armor:
		damage = maxi(damage - get_armor(), 1)
	damage = status.absorb(damage)
	if damage <= 0:
		return 0

	# Golpe letal evitado (ROLLBACK, Fusível...): quem salvou já ajustou a vida.
	if damage >= stats.health and status.try_prevent_death():
		took_damage.emit(0, source)
		return 0

	var dealt := mini(damage, stats.health)
	var killing_blow := damage >= stats.health

	if Fx.is_alive(source) and source != self:
		var lifesteal: float = source.get_lifesteal()
		if lifesteal > 0.0:
			source.heal(roundi(dealt * lifesteal), false)
		if source.stats.team == UnitStats.Team.PLAYER:
			RunController.record_damage(source.stats.name, dealt)

	took_damage.emit(dealt, source)
	if killing_blow and Fx.is_alive(source):
		source.killed_enemy.emit(self)
	gain_mana(Balance.cfg.mana_on_hit_taken)
	stats.health -= damage
	return dealt


func heal(amount: int, show_text := true) -> void:
	if not Fx.is_alive(self) or amount <= 0:
		return
	var final_amount := roundi(amount * status.healing_received_mult)
	var missing := stats.get_max_health() - stats.health
	final_amount = mini(final_amount, missing)
	if final_amount <= 0:
		return
	stats.health += final_amount
	if show_text:
		Fx.float_text(self, global_position, "+%s" % final_amount, Fx.COLOR_HEAL)


func add_shield(amount: int, duration := -1.0) -> void:
	status.add_shield(amount, duration)


func stun(duration: float) -> void:
	if not Fx.is_alive(self) or duration <= 0.0:
		return
	if status.stun_immunity_charges > 0:
		status.stun_immunity_charges -= 1
		Fx.float_text(self, global_position, "imune!", Fx.COLOR_SHIELD)
		return
	if stats.displacement_immune:
		duration *= 0.5
	unit_ai.stun(duration)


func gain_mana(amount: int) -> void:
	if stats.max_mana <= 0 or status.is_encrypted() or not unit_ai.enabled:
		return
	stats.mana = mini(stats.mana + amount, stats.max_mana)


func _on_hurt(damage: int, source: Variant) -> void:
	take_damage(damage, source if is_instance_valid(source) else null)


func _on_shield_changed(total: int) -> void:
	health_bar.self_modulate = Fx.COLOR_SHIELD if total > 0 else Color.WHITE
