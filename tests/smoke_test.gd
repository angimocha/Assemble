extends Node
## Teste de fumaça (headless): carrega a Arena, monta times aleatórios com
## todos os personagens, roda várias batalhas aceleradas e imprime o resultado.
## Uso:
##   Godot --headless --path . res://tests/smoke_test.tscn
## Erros de script aparecem no log; o teste termina com "SMOKE TEST FIM".

const ARENA := preload("res://scenes/arena/arena.tscn")
const UNIT_SCENE := preload("res://scenes/unit/unit.tscn")
const POOL := preload("res://data/unit_pool/unit_pool.tres")
const ITEM_DB := preload("res://data/items/item_db.tres")
const BATTLES := 8

var arena: Arena
var results: Array[String] = []


func _ready() -> void:
	Progress.enabled = false
	Engine.time_scale = 6.0
	Arena.run_enabled = false
	arena = ARENA.instantiate()
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	await _test_merge_items()
	for i in BATTLES:
		await _run_battle(i)
	for i in 3:
		await _run_boss_battle(i)
	print("SMOKE TEST RESULTADOS: ", " | ".join(results))
	print("SMOKE TEST FIM")
	get_tree().quit()


## Chefe contra um time forte (7 unidades tier 2 com itens): confere que as
## mecânicas rodam e que ele é vencível.
func _run_boss_battle(index: int) -> void:
	var grid := arena.game_area.unit_grid
	for unit: Unit in grid.get_all_units():
		grid.remove_unit(grid.get_tile_of(unit))
		unit.queue_free()
	await get_tree().process_frame
	var team: Array = ["postgresql", "perl", "serra_circular", "martelo_pneumatico", "gnu", "torreta", "drone_soldador"]
	for i in team.size():
		var unit := UNIT_SCENE.instantiate() as Unit
		grid.add_child(unit)
		var tile := Vector2i(3 if i < 4 else 1, [1, 2, 4, 5, 2, 3, 4][i])
		grid.add_unit(tile, unit)
		unit.global_position = arena.game_area.get_global_from_tile(tile) - Arena.HALF_CELL_SIZE
		unit.stats = load("res://data/units/%s.tres" % team[i])
		unit.stats.tier = 2
		unit.item_handler.add_item((ITEM_DB.combined[(i + index) % ITEM_DB.combined.size()] as Item).duplicate())
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 + index
	arena.battle_handler.setup_encounter(EnemyGenerator.generate(9, RunNode.Type.BOSS, POOL.available_units, ITEM_DB, rng))
	arena.battle_handler.time_limit = Balance.cfg.boss_battle_time_limit
	await get_tree().process_frame
	var state := {"done": false, "text": ""}
	arena.battle_handler.battle_finished.connect(func(victory: bool, _t: int, timed_out: bool):
		state.done = true
		state.text = "chefe%s:%s%s" % [index, "V" if victory else "D", "(timeout)" if timed_out else ""], CONNECT_ONE_SHOT)
	arena.battle_handler.game_state.current_phase = GameState.Phase.BATTLE
	var elapsed := 0.0
	while not state.done and elapsed < 200.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	results.append(state.text if state.done else "chefe%s:TRAVOU" % index)
	arena.battle_handler.time_limit = 0.0
	for _f in 3:
		await get_tree().process_frame


## Merge 3 -> 1 com itens: nenhum item pode sumir nem duplicar.
func _test_merge_items() -> void:
	var bench_items: BenchItems = arena.bench_items
	var stats: UnitStats = POOL.available_units[0]
	var created: Array[Unit] = []
	for i in 3:
		arena.unit_spawner.spawn_unit(stats)
	for node: Node in get_tree().get_nodes_in_group("units"):
		if (node as Unit).stats.name == stats.name:
			created.append(node)
	var ids: Array[int] = []
	for unit in created:
		for k in 2:
			var item := (ITEM_DB.components[(k + created.find(unit)) % ITEM_DB.components.size()] as Item).duplicate()
			ids.append(item.get_instance_id())
			unit.item_handler.add_item(item)
	var before := _count_all_items()
	await get_tree().create_timer(3.0).timeout
	var after := _count_all_items()
	var survivors := get_tree().get_nodes_in_group("units").filter(
		func(u): return (u as Unit).stats.name == stats.name and not u.is_queued_for_deletion())
	var tier: int = survivors[0].stats.tier if not survivors.is_empty() else -1
	# remoção: tira o primeiro item da unidade resultante
	var removed_ok := false
	if not survivors.is_empty():
		var item: Item = (survivors[0] as Unit).item_handler.remove_item_at(0)
		if item:
			bench_items.add_item(item)
			removed_ok = _count_all_items() == after
	print("SMOKE MERGE: itens antes=%s depois=%s tier=%s remocao_ok=%s" % [before, after, tier, removed_ok])
	results.append("merge:%s" % ("OK" if before == after and tier == 2 and removed_ok else "FALHOU"))
	for unit in survivors:
		bench_items.add_items((unit as Unit).item_handler.take_all_items())
		unit.queue_free()
	await get_tree().process_frame


## Itens equipados (componentes contam 1, combinados contam 2) + inventário.
func _count_all_items() -> int:
	var total := 0
	for node: Node in get_tree().get_nodes_in_group("units"):
		if node.is_queued_for_deletion():
			continue
		for item: Item in (node as Unit).item_handler.equipped_items:
			if item:
				total += 1 if item.component else 2
	for slot: Marker2D in arena.bench_items.slots:
		for child in slot.get_children():
			if not child.is_queued_for_deletion() and child is BenchItem:
				total += 1 if child.item.component else 2
	for item in arena.bench_items.pending:
		total += 1 if item.component else 2
	return total


func _run_battle(index: int) -> void:
	var grid := arena.game_area.unit_grid
	# limpa o tabuleiro
	for unit: Unit in grid.get_all_units():
		grid.remove_unit(grid.get_tile_of(unit))
		unit.queue_free()
	await get_tree().process_frame

	var units := POOL.available_units.duplicate()
	units.shuffle()
	var team_size := 3 + index % 4
	for i in team_size:
		var stats: UnitStats = units[i]
		var unit := UNIT_SCENE.instantiate() as Unit
		grid.add_child(unit)
		var tile := Vector2i(i % 4, 1 + (i * 2) % 6)
		while grid.is_tile_occupied(tile):
			tile = grid.get_first_empty_tile()
		grid.add_unit(tile, unit)
		unit.global_position = arena.game_area.get_global_from_tile(tile) - Arena.HALF_CELL_SIZE
		unit.stats = stats
		unit.stats.tier = 1 + (index + i) % 3
		# itens aleatórios
		var components := ITEM_DB.components
		if not components.is_empty():
			for k in (index + i) % 3:
				unit.item_handler.add_item((components.pick_random() as Item).duplicate())

	var enemies: Array = []
	var enemy_units := POOL.available_units.duplicate()
	enemy_units.shuffle()
	for i in 3 + index % 3:
		enemies.append({"stats": enemy_units[i], "tier": 1 + i % 2, "tile": Vector2i(5 + i % 4, i * 2 % 7)})
	arena.battle_handler.setup_encounter(enemies)
	await get_tree().process_frame

	var state := {"done": false, "text": ""}
	var on_finish := func(victory: bool, tiers_left: int, timed_out: bool):
		state.done = true
		state.text = "%s:%s%s" % [index, "V" if victory else "D", " (timeout)" if timed_out else ""]
	arena.battle_handler.battle_finished.connect(on_finish, CONNECT_ONE_SHOT)
	arena.battle_handler.game_state.current_phase = GameState.Phase.BATTLE
	var elapsed := 0.0
	while not state.done and elapsed < 150.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if not state.done:
		state.text = "%s:TRAVOU" % index
		arena.battle_handler.game_state.current_phase = GameState.Phase.PREPARATION
	results.append(state.text)
	for _f in 3:
		await get_tree().process_frame
