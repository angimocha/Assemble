class_name BattleHandler
extends Node
## Monta e conduz as batalhas: cria as cópias de batalha das unidades do
## jogador, posiciona os inimigos do encontro atual, aplica itens/traits
## dos dois times, liga as IAs e detecta o fim da luta.

## Encontro de teste usado só se nenhum encontro foi preparado (ex.: cena aberta direto no editor).
const FALLBACK_POSITIONS: Array[Vector2i] = [Vector2i(6, 2), Vector2i(6, 4), Vector2i(8, 3)]
const MALWARE := preload("res://data/enemies/malware.tres")

signal player_won
signal enemy_won
## Resultado detalhado: enemy_tiers_left = soma dos tiers dos inimigos sobreviventes.
signal battle_finished(victory: bool, enemy_tiers_left: int, timed_out: bool)

@export var game_state: GameState
@export var game_area: PlayArea
@export var game_area_unit_grid: UnitGrid
@export var battle_unit_grid: UnitGrid
@export var trait_tracker: TraitTracker

@onready var scene_spawner: SceneSpawner = $SceneSpawner

var time_limit_timer: Timer
## Duração máxima da próxima batalha (s). O RunController ajusta para o chefe.
var time_limit := 0.0
var _last_phase: GameState.Phase = GameState.Phase.PREPARATION


static func get_instance(node: Node) -> BattleHandler:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group("battle_handler") as BattleHandler


func _ready() -> void:
	add_to_group("battle_handler")
	game_state.changed.connect(_on_game_state_changed)
	time_limit_timer = Timer.new()
	time_limit_timer.one_shot = true
	time_limit_timer.timeout.connect(_on_time_limit)
	add_child(time_limit_timer)


# ------------------------------------------------------------ encontro

## Posiciona os inimigos do próximo combate (visíveis na preparação).
## Cada entrada: {"stats": UnitStats, "tier": int, "tile": Vector2i, "items": Array[Item]}
func setup_encounter(enemies: Array) -> void:
	clear_enemies()
	for spec: Dictionary in enemies:
		spawn_enemy(spec.stats, spec.get("tier", 1), spec.tile, spec.get("items", []))
	UnitNavigation.update_occupied_tiles()


func clear_enemies() -> void:
	for unit: Node in get_tree().get_nodes_in_group("enemy_units"):
		var tile := battle_unit_grid.get_tile_of(unit)
		if tile != Vector2i(-1, -1):
			battle_unit_grid.remove_unit(tile)
		unit.remove_from_group("enemy_units")
		unit.queue_free()


func spawn_enemy(stats_res: UnitStats, tier: int, tile: Vector2i, items: Array = []) -> BattleUnit:
	if not UnitNavigation.is_tile_free(tile):
		tile = UnitNavigation.find_free_tile_near(tile, 3)
		if tile == Vector2i(-1, -1):
			return null
	var stats_copy := stats_res.duplicate() as UnitStats
	stats_copy.team = UnitStats.Team.ENEMY
	stats_copy.tier = clampi(tier, 1, 3)
	var new_unit := scene_spawner.spawn_scene(battle_unit_grid) as BattleUnit
	new_unit.add_to_group("enemy_units")
	new_unit.stats = stats_copy
	_setup_battle_unit(tile, new_unit)
	for item: Item in items:
		if item:
			new_unit.item_handler.add_item(item.duplicate())
	return new_unit


## Cria uma unidade invocada no meio da batalha (ex.: mini-drone, Bugs do chefe).
func spawn_summon(stats_res: UnitStats, team: UnitStats.Team, near: BattleUnit, tier := 1) -> BattleUnit:
	if not game_state.is_battling() or not Fx.is_alive(near):
		return null
	var tile := UnitNavigation.find_free_tile_near(UnitNavigation.get_unit_tile(near), 3)
	if tile == Vector2i(-1, -1):
		return null
	var stats_copy := stats_res.duplicate() as UnitStats
	stats_copy.team = team
	stats_copy.tier = clampi(tier, 1, 3)
	var new_unit := scene_spawner.spawn_scene(battle_unit_grid) as BattleUnit
	new_unit.add_to_group(UnitStats.ALLIES[team])
	new_unit.stats = stats_copy
	_setup_battle_unit(tile, new_unit)
	new_unit.start_battle()
	UnitNavigation.update_occupied_tiles()
	new_unit.unit_ai.enabled = true
	Fx.sparks(new_unit, new_unit.global_position, Fx.COLOR_INFO, 0.7, 8)
	return new_unit


# ------------------------------------------------------------ preparação da luta

func _setup_battle_unit(unit_coord: Vector2i, new_unit: BattleUnit) -> void:
	new_unit.stats.reset_health()
	new_unit.stats.reset_mana()
	new_unit.global_position = game_area.get_global_from_tile(unit_coord) + Vector2(0, -Arena.QUARTER_CELL_SIZE.y)
	new_unit.tree_exited.connect(_on_battle_unit_died)
	battle_unit_grid.add_unit(unit_coord, new_unit)


func _add_items(unit: Unit, new_unit: BattleUnit) -> void:
	unit.item_handler.copy_items_to(new_unit.item_handler)
	new_unit.item_handler.items_changed.connect(_on_battle_unit_items_changed.bind(unit, new_unit))
	new_unit.item_handler.item_removed.connect(_on_battle_unit_item_removed.bind(new_unit))


func _apply_item_modifiers(new_unit: BattleUnit) -> void:
	for item: Item in new_unit.item_handler.equipped_items:
		if item:
			item.apply_modifiers(new_unit.modifier_handler)
			item.apply_battle_stats(new_unit)


## Aplica os bônus das composições ativas de um time.
func _apply_team_traits(units: Array[BattleUnit]) -> void:
	var counts := Trait.count_unique_units(units.map(func(u: BattleUnit): return u.stats))
	for unit_trait: Trait in counts:
		var bonus := unit_trait.get_active_bonus(counts[unit_trait])
		if not bonus:
			continue
		for unit: BattleUnit in units:
			if bonus.affects_all_allies or unit.stats.traits.has(unit_trait):
				bonus.apply_bonus(unit)


func _clean_up_fight() -> void:
	time_limit_timer.stop()
	get_tree().call_group("player_units", "queue_free")
	get_tree().call_group("enemy_units", "queue_free")
	get_tree().call_group("unit_abilities", "queue_free")
	get_tree().call_group("units", "show")


func _prepare_fight() -> void:
	for unit: Unit in game_area_unit_grid.get_all_units():
		unit.hide()

	var player_units: Array[BattleUnit] = []
	for unit_coord: Vector2i in game_area_unit_grid.get_all_occupied_tiles():
		var unit: Unit = game_area_unit_grid.units[unit_coord]
		var new_unit := scene_spawner.spawn_scene(battle_unit_grid) as BattleUnit
		new_unit.add_to_group("player_units")
		new_unit.stats = unit.stats
		new_unit.stats.team = UnitStats.Team.PLAYER
		_setup_battle_unit(unit_coord, new_unit)
		_add_items(unit, new_unit)
		player_units.append(new_unit)

	if get_tree().get_nodes_in_group("enemy_units").is_empty():
		for tile in FALLBACK_POSITIONS:
			spawn_enemy(MALWARE, 1, tile)

	var enemy_units: Array[BattleUnit] = []
	for node: Node in get_tree().get_nodes_in_group("enemy_units"):
		var enemy := node as BattleUnit
		enemy.stats.reset_health()
		enemy.stats.reset_mana()
		enemy_units.append(enemy)

	var battle_units: Array[BattleUnit] = player_units + enemy_units
	for battle_unit in battle_units:
		_apply_item_modifiers(battle_unit)
	_apply_team_traits(player_units)
	Progress.record_traits(Trait.count_unique_units(player_units.map(func(u: BattleUnit): return u.stats)))
	_apply_team_traits(enemy_units)

	UnitNavigation.update_occupied_tiles()
	battle_units.shuffle()

	for battle_unit in battle_units:
		battle_unit.start_battle()
		for item: Item in battle_unit.item_handler.equipped_items:
			if item:
				item.apply_bonus_effect(battle_unit)

	for battle_unit in battle_units:
		battle_unit.unit_ai.enabled = true

	var limit := time_limit if time_limit > 0.0 else Balance.cfg.battle_time_limit
	time_limit_timer.start(limit)


func _finish_battle(victory: bool, timed_out := false) -> void:
	var tiers_left := 0
	for enemy: Node in get_tree().get_nodes_in_group("enemy_units"):
		if Fx.is_alive(enemy) and not (enemy as BattleUnit).stats.is_summon:
			tiers_left += (enemy as BattleUnit).stats.tier
	game_state.current_phase = GameState.Phase.PREPARATION
	if victory:
		player_won.emit()
	else:
		enemy_won.emit()
	battle_finished.emit(victory, tiers_left, timed_out)


func _on_battle_unit_died() -> void:
	# We already concluded the battle!
	# or we are quitting the game
	if not is_inside_tree() or game_state.current_phase == GameState.Phase.PREPARATION:
		return

	if get_tree().get_node_count_in_group("enemy_units") == 0:
		_finish_battle(true)
	elif get_tree().get_node_count_in_group("player_units") == 0:
		_finish_battle(false)


func _on_time_limit() -> void:
	if game_state.is_battling():
		TooltipHandler.show_timed_popup("Tempo esgotado! (timeout)", 2.0)
		_finish_battle(false, true)


func _on_battle_unit_items_changed(unit: Unit, battle_unit: BattleUnit) -> void:
	if not is_instance_valid(unit):
		return
	battle_unit.item_handler.copy_items_to(unit.item_handler)

	for item: Item in battle_unit.item_handler.equipped_items:
		if item:
			item.remove_modifiers(battle_unit.modifier_handler)
			item.apply_modifiers(battle_unit.modifier_handler)


func _on_battle_unit_item_removed(item: Item, battle_unit: BattleUnit) -> void:
	item.remove_modifiers(battle_unit.modifier_handler)


func _on_game_state_changed() -> void:
	# Só reage a mudanças reais de fase (GameState também avisa outras mudanças).
	if game_state.current_phase == _last_phase:
		return
	_last_phase = game_state.current_phase
	match game_state.current_phase:
		GameState.Phase.PREPARATION:
			_clean_up_fight()
		GameState.Phase.BATTLE:
			_prepare_fight()
