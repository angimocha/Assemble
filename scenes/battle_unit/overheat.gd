class_name Overheat
extends Node
## Superaquecimento (GDD): cada ataque aquece a unidade e aumenta sua
## velocidade de ataque. Com a barra cheia ela entra em Thermal Throttling
## (fica parada resfriando) e solta uma explosão térmica ao redor.
## Valores em BalanceConfig (grupo "Superaquecimento").

const SOURCE := "overheat"

var unit: BattleUnit
var heat := 0.0
## Multiplicador de calor ganho (Dissipador de Calor reduz).
var heat_gain_mult := 1.0


func _init(owner_unit: BattleUnit) -> void:
	unit = owner_unit
	name = "Overheat"


func _ready() -> void:
	unit.attack_landed.connect(_on_attack_landed)


func _on_attack_landed(_target: BattleUnit) -> void:
	if unit.unit_ai.is_stunned():
		return
	heat = minf(heat + Balance.cfg.overheat_heat_per_attack * heat_gain_mult, 100.0)
	_update_bonus()
	if heat >= 100.0:
		_throttle()


func _update_bonus() -> void:
	var bonus := Balance.cfg.overheat_max_attack_speed_bonus * heat / 100.0
	Effects.add(unit, Modifier.Type.UNIT_ATKSPEED, Effects.percent(bonus, SOURCE))
	# Fica mais avermelhado conforme esquenta.
	var t := heat / 100.0
	unit.skin.modulate = Color.WHITE.lerp(Fx.COLOR_HEAT, t * 0.8)


func _throttle() -> void:
	heat = 0.0
	Effects.remove(unit, Modifier.Type.UNIT_ATKSPEED, SOURCE)
	unit.skin.modulate = Color.WHITE

	var radius := Balance.cfg.overheat_explosion_radius_tiles
	var damage: int = Balance.pick(Balance.cfg.overheat_explosion_damage, unit.stats.tier - 1, 10)
	Fx.float_text(unit, unit.global_position, "superaqueceu!", Fx.COLOR_HEAT)
	Fx.sparks(unit, unit.global_position, Fx.COLOR_HEAT, radius, 14)
	for enemy in Fx.in_radius(Fx.get_enemies(unit), unit.global_position, radius):
		enemy.take_damage(damage, unit, true)

	# Thermal Throttling ignora imunidades: é a própria unidade resfriando.
	unit.unit_ai.stun(Balance.cfg.overheat_throttle_duration)
