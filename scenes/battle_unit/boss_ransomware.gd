class_name BossRansomware
extends Node
## Chefe do Ato 1 — "Ransomware". Mecânicas (valores em BalanceConfig, grupo "Chefe"):
## - Criptografar: de tempos em tempos, unidades do jogador ficam sem ganhar
##   mana e mais lentas por alguns segundos.
## - Invocar: chama Bugs e Malwares (até um limite vivo ao mesmo tempo).
## - Backup Criptografado: abaixo de 50% de vida, ganha um escudo grande e
##   fica enfurecido (mais vel. de ataque e invoca mais rápido).
## - Ao ser derrotado, todos os lacaios somem ("descriptografados").

const MINIONS: Array[UnitStats] = [
	preload("res://data/units/boss/bug.tres"),
	preload("res://data/enemies/malware.tres"),
]

var boss: BattleUnit
var encrypt_timer := 0.0
var summon_timer := 0.0
var summon_interval := 0.0
var minions: Array[BattleUnit] = []
var enraged := false
var _summon_index := 0


func _init(owner_unit: BattleUnit) -> void:
	boss = owner_unit
	name = "BossRansomware"


func _ready() -> void:
	var cfg := Balance.cfg
	encrypt_timer = cfg.boss_encrypt_interval * 0.6
	summon_interval = cfg.boss_summon_interval
	summon_timer = summon_interval * 0.5
	boss.status.on_low_health(0.5, _backup_criptografado)
	boss.tree_exiting.connect(_on_boss_defeated)


func _process(delta: float) -> void:
	if not boss.unit_ai.enabled or not Fx.is_alive(boss):
		return
	encrypt_timer -= delta
	summon_timer -= delta
	if encrypt_timer <= 0.0:
		encrypt_timer = Balance.cfg.boss_encrypt_interval
		_encrypt()
	if summon_timer <= 0.0:
		summon_timer = summon_interval
		_summon()


func _encrypt() -> void:
	var targets := Fx.get_enemies(boss).filter(func(u: BattleUnit) -> bool: return not u.status.is_encrypted())
	targets.shuffle()
	var count := mini(Balance.cfg.boss_encrypt_targets, targets.size())
	if count == 0:
		return
	Fx.float_text(boss, boss.global_position, "CRIPTOGRAFANDO...", Fx.COLOR_CRYPTO)
	for i in count:
		var target: BattleUnit = targets[i]
		target.status.encrypt(Balance.cfg.boss_encrypt_duration)
		Fx.sparks(boss, target.global_position, Fx.COLOR_CRYPTO, 0.6, 8)


func _summon() -> void:
	minions = minions.filter(Fx.is_alive)
	var handler := BattleHandler.get_instance(boss)
	if not handler:
		return
	var free_slots := Balance.cfg.boss_max_minions - minions.size()
	for i in mini(Balance.cfg.boss_summon_count, free_slots):
		var minion_stats: UnitStats = MINIONS[_summon_index % MINIONS.size()]
		_summon_index += 1
		var minion := handler.spawn_summon(minion_stats, boss.stats.team, boss, 1 + int(enraged))
		if minion:
			minions.append(minion)
	if free_slots > 0:
		Fx.float_text(boss, boss.global_position, "invocou lacaios!", Fx.COLOR_DAMAGE)


func _backup_criptografado() -> void:
	if enraged or not Fx.is_alive(boss):
		return
	enraged = true
	boss.add_shield(roundi(boss.stats.get_max_health() * Balance.cfg.boss_backup_shield))
	Effects.add(boss, Modifier.Type.UNIT_ATKSPEED, Effects.percent(Balance.cfg.boss_enrage_attack_speed, "boss_enrage"))
	summon_interval *= 0.7
	boss.skin.modulate = Color(1.0, 0.6, 0.9)
	Fx.float_text(boss, boss.global_position, "BACKUP CRIPTOGRAFADO!", Fx.COLOR_CRYPTO)
	Fx.sparks(boss, boss.global_position, Fx.COLOR_CRYPTO, 2.0, 20)


func _on_boss_defeated() -> void:
	for minion in minions:
		if Fx.is_alive(minion):
			minion.queue_free()
