extends Node

signal path_calculated(points: Array[Vector2i], moving_unit: BattleUnit)

const NEIGHBORS: Array[Vector2i] = [
	Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)
]

var battle_grid: UnitGrid
var game_area: PlayArea
var astar_grid: AStarGrid2D
var full_grid_region: Rect2i


func initialize(grid: UnitGrid, area: PlayArea) -> void:
	battle_grid = grid
	game_area = area

	full_grid_region = Rect2i(Vector2i.ZERO, battle_grid.size)

	astar_grid = AStarGrid2D.new()
	astar_grid.region = full_grid_region
	astar_grid.cell_size = Arena.CELL_SIZE
	astar_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar_grid.update()

	battle_grid.unit_grid_changed.connect(update_occupied_tiles)


func update_occupied_tiles() -> void:
	if not astar_grid:
		return
	astar_grid.fill_solid_region(full_grid_region, false)

	for id: Vector2i in battle_grid.get_all_occupied_tiles():
		astar_grid.set_point_solid(id)


func get_next_position(moving_unit: BattleUnit, target_unit: BattleUnit) -> Vector2:
	var unit_tile := game_area.get_tile_from_global(moving_unit.global_position)
	var target_tile := game_area.get_tile_from_global(target_unit.global_position)

	# STEP 1: remove the unit's current position as a solid
	# and calculate path
	astar_grid.set_point_solid(unit_tile, false)
	var path := astar_grid.get_id_path(unit_tile, target_tile, true)
	path_calculated.emit(path, moving_unit)

	# STEP 2: when there is no adjacent tile next to the moving unit
	# we stay there and add it back as a solid
	if path.size() <= 1 or (path.size() == 1 and path[0] == unit_tile):
		astar_grid.set_point_solid(unit_tile, true)
		return Vector2(-1, -1)

	# STEP 3: but when there is a valid next tile we update the grid,
	# set the next position to solid, and return the new coordinates
	var next_tile := path[1]
	battle_grid.remove_unit(unit_tile)
	battle_grid.add_unit(next_tile, moving_unit)
	astar_grid.set_point_solid(next_tile, true)
	return game_area.get_global_from_tile(next_tile)


# ------------------------------------------------------------ deslocamento

func get_unit_tile(unit: BattleUnit) -> Vector2i:
	var tile := battle_grid.get_tile_of(unit)
	if tile == Vector2i(-1, -1):
		tile = game_area.get_tile_from_global(unit.global_position)
	return tile


func is_tile_free(tile: Vector2i) -> bool:
	return battle_grid.is_tile_in_bounds(tile) and not battle_grid.is_tile_occupied(tile)


## Tile livre mais próximo de `center` (procura em anéis). Opcionalmente prefere
## tiles mais próximos de `prefer_towards`.
func find_free_tile_near(center: Vector2i, max_radius := 3, prefer_towards := Vector2i(-1, -1)) -> Vector2i:
	for radius in range(1, max_radius + 1):
		var candidates: Array[Vector2i] = []
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				if maxi(absi(x), absi(y)) != radius:
					continue
				var tile := center + Vector2i(x, y)
				if is_tile_free(tile):
					candidates.append(tile)
		if candidates.is_empty():
			continue
		if prefer_towards != Vector2i(-1, -1):
			candidates.sort_custom(func(a: Vector2i, b: Vector2i):
				return a.distance_squared_to(prefer_towards) < b.distance_squared_to(prefer_towards))
		return candidates[0]
	return Vector2i(-1, -1)


## Move a unidade para um tile livre, atualizando grid e A*. Retorna true se moveu.
func move_unit_to_tile(unit: BattleUnit, tile: Vector2i, duration := 0.2, force := false) -> bool:
	if not is_instance_valid(unit) or not is_tile_free(tile):
		return false
	if unit.stats.displacement_immune and not force:
		return false

	unit.unit_ai.interrupt()
	var old_tile := get_unit_tile(unit)
	if battle_grid.is_tile_in_bounds(old_tile) and battle_grid.units[old_tile] == unit:
		battle_grid.remove_unit(old_tile)
	battle_grid.add_unit(tile, unit)
	update_occupied_tiles()

	var final_pos := game_area.get_global_from_tile(tile) + Vector2(0, -Arena.QUARTER_CELL_SIZE.y)
	var tween := unit.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(unit, "global_position", final_pos, duration)
	return true


## Empurra `unit` para longe de `from_pos` até `tiles` casas (para onde houver espaço).
func push_unit(unit: BattleUnit, from_pos: Vector2, tiles: int) -> bool:
	if not is_instance_valid(unit) or tiles <= 0 or unit.stats.displacement_immune:
		return false
	var start := get_unit_tile(unit)
	var dir_f := (unit.global_position - from_pos).normalized()
	var dir := Vector2i(roundi(dir_f.x), roundi(dir_f.y))
	if dir == Vector2i.ZERO:
		dir = Vector2i.RIGHT if unit.stats.team == UnitStats.Team.ENEMY else Vector2i.LEFT
	var destination := start
	for i in tiles:
		var next := destination + dir
		if not is_tile_free(next):
			break
		destination = next
	if destination == start:
		return false
	return move_unit_to_tile(unit, destination, 0.15 + 0.05 * tiles)


## Puxa `unit` para o tile livre mais próximo de `puller`.
func pull_unit(unit: BattleUnit, puller: BattleUnit) -> bool:
	if not is_instance_valid(unit) or unit.stats.displacement_immune:
		return false
	var tile := find_free_tile_near(get_unit_tile(puller), 2, get_unit_tile(unit))
	if tile == Vector2i(-1, -1):
		return false
	return move_unit_to_tile(unit, tile, 0.3)
