class_name StatusHandler
extends Node
## Estados temporários de uma BattleUnit: escudos, buffs com duração,
## regeneração, redução de armadura, criptografia (chefe) e bônus extras
## (crítico, roubo de vida, dano) vindos de traits, itens e passivas.

signal shield_changed(total: int)

var unit: BattleUnit

## Escudos ativos: [{amount, time_left}] (time_left < 0 = até acabar a batalha)
var _shields: Array[Dictionary] = []
## Modificadores temporários: [{type, source, time_left}]
var _timed_modifiers: Array[Dictionary] = []
## Regeneração: source -> fração da vida máxima por segundo
var _regen: Dictionary[String, float] = {}
var _regen_accumulator := 0.0

var armor_shred_stacks := 0
var encrypted_time := 0.0
## Ignora o próximo atordoamento (Diodo Zener).
var stun_immunity_charges := 0

## Bônus somados por traits/itens/passivas.
var bonus_crit_chance := 0.0
var bonus_crit_damage := 0.0
var bonus_lifesteal := 0.0
## Multiplicador de dano extra (0.1 = +10%) — usado pelos acúmulos de Cibernética.
var bonus_damage_pct := 0.0
## Multiplicador de cura recebida.
var healing_received_mult := 1.0
## Funções chamadas quando a unidade receberia dano letal.
## Devem retornar true se salvaram a unidade (ex.: Fusível, Rollback).
var death_savers: Array[Callable] = []
## Gatilhos de vida baixa: [{threshold, callback}] — disparam uma vez.
var _low_health_triggers: Array[Dictionary] = []


func _init(owner_unit: BattleUnit) -> void:
	unit = owner_unit
	name = "StatusHandler"


func _process(delta: float) -> void:
	if not unit.unit_ai.enabled:
		return
	_tick_shields(delta)
	_tick_modifiers(delta)
	_tick_regen(delta)
	_check_low_health()
	if encrypted_time > 0.0:
		encrypted_time -= delta
		if encrypted_time <= 0.0:
			_end_encryption()


# ------------------------------------------------------------ escudo

func add_shield(amount: int, duration := -1.0) -> void:
	if amount <= 0:
		return
	_shields.append({"amount": amount, "time_left": duration})
	shield_changed.emit(get_shield())
	Fx.float_text(unit, unit.global_position, "+%s escudo" % amount, Fx.COLOR_SHIELD)


func get_shield() -> int:
	var total := 0
	for s in _shields:
		total += s.amount
	return total


## Consome escudo e retorna o dano que sobrou.
func absorb(damage: int) -> int:
	var remaining := damage
	while remaining > 0 and not _shields.is_empty():
		var s: Dictionary = _shields[0]
		var used := mini(s.amount, remaining)
		s.amount -= used
		remaining -= used
		if s.amount <= 0:
			_shields.remove_at(0)
	if remaining != damage:
		shield_changed.emit(get_shield())
	return remaining


func _tick_shields(delta: float) -> void:
	var changed := false
	for i in range(_shields.size() - 1, -1, -1):
		var s: Dictionary = _shields[i]
		if s.time_left < 0.0:
			continue
		s.time_left -= delta
		if s.time_left <= 0.0:
			_shields.remove_at(i)
			changed = true
	if changed:
		shield_changed.emit(get_shield())


# ------------------------------------------------------------ buffs temporários

## Adiciona um modificador que expira depois de `duration` segundos.
func add_timed_modifier(type: Modifier.Type, value: ModifierValue, duration: float) -> void:
	var modifier := unit.modifier_handler.get_modifier(type)
	if not modifier:
		return
	modifier.add_new_value(value)
	for entry in _timed_modifiers:
		if entry.type == type and entry.source == value.source:
			entry.time_left = maxf(entry.time_left, duration)
			return
	_timed_modifiers.append({"type": type, "source": value.source, "time_left": duration})


## +X de chance de crítico por um tempo.
func add_crit_buff(bonus: float, duration: float) -> void:
	bonus_crit_chance += bonus
	get_tree().create_timer(duration, false).timeout.connect(_remove_crit_buff.bind(bonus))


func _remove_crit_buff(bonus: float) -> void:
	bonus_crit_chance -= bonus


## Chama `callback` uma vez quando a vida ficar abaixo de `threshold` (0-1).
func on_low_health(threshold: float, callback: Callable) -> void:
	_low_health_triggers.append({"threshold": threshold, "callback": callback})


func _check_low_health() -> void:
	if _low_health_triggers.is_empty() or unit.stats.health <= 0:
		return
	var pct := unit.stats.get_health_percentage()
	for i in range(_low_health_triggers.size() - 1, -1, -1):
		var trigger: Dictionary = _low_health_triggers[i]
		if pct < trigger.threshold:
			_low_health_triggers.remove_at(i)
			trigger.callback.call()


## Atalho: +X% de vel. de ataque por um tempo.
func add_attack_speed_buff(percent: float, duration: float, source: String) -> void:
	add_timed_modifier(Modifier.Type.UNIT_ATKSPEED, Effects.percent(percent, source), duration)


func _tick_modifiers(delta: float) -> void:
	for i in range(_timed_modifiers.size() - 1, -1, -1):
		var entry: Dictionary = _timed_modifiers[i]
		entry.time_left -= delta
		if entry.time_left <= 0.0:
			var modifier := unit.modifier_handler.get_modifier(entry.type)
			if modifier:
				modifier.remove_value(entry.source)
			_timed_modifiers.remove_at(i)


# ------------------------------------------------------------ regeneração

func set_regen(source: String, fraction_per_second: float) -> void:
	_regen[source] = fraction_per_second


func _tick_regen(delta: float) -> void:
	if _regen.is_empty() or unit.stats.health <= 0:
		return
	var total := 0.0
	for value: float in _regen.values():
		total += value
	_regen_accumulator += total * unit.stats.get_max_health() * delta
	if _regen_accumulator >= 1.0:
		var amount := floori(_regen_accumulator)
		_regen_accumulator -= amount
		unit.heal(amount, false)


# ------------------------------------------------------------ debuffs

func add_armor_shred(stacks: int) -> void:
	armor_shred_stacks = mini(armor_shred_stacks + stacks, Balance.cfg.armor_shred_max_stacks)


func get_armor_reduction() -> int:
	return armor_shred_stacks * Balance.cfg.armor_shred_per_stack


func encrypt(duration: float) -> void:
	if encrypted_time <= 0.0:
		add_timed_modifier(
			Modifier.Type.UNIT_ATKSPEED,
			Effects.percent(-Balance.cfg.boss_encrypt_attack_speed_penalty, "encrypted"),
			duration
		)
		unit.modulate = Fx.COLOR_CRYPTO
		Fx.float_text(unit, unit.global_position, "criptografado!", Fx.COLOR_CRYPTO)
	encrypted_time = maxf(encrypted_time, duration)


func is_encrypted() -> bool:
	return encrypted_time > 0.0


func _end_encryption() -> void:
	encrypted_time = 0.0
	unit.modulate = Color.WHITE


## Remove debuffs (Roomba "Modo Limpeza").
func cleanse() -> void:
	armor_shred_stacks = 0
	if is_encrypted():
		var modifier := unit.modifier_handler.get_modifier(Modifier.Type.UNIT_ATKSPEED)
		if modifier:
			modifier.remove_value("encrypted")
		_end_encryption()
	unit.unit_ai.clear_stun()


## Tenta salvar a unidade de um golpe letal.
func try_prevent_death() -> bool:
	for saver in death_savers.duplicate():
		if saver.is_valid() and saver.call():
			death_savers.erase(saver)
			return true
	return false
