class_name UnitGrid
extends Node2D

signal unit_grid_changed

@export var size: Vector2i

var units: Dictionary


func _ready() -> void:
	for i in size.x:
		for j in size.y:
			units[Vector2i(i, j)] = null


func add_unit(tile: Vector2i, unit: Node) -> void:
	# Uma unidade ocupa um único tile: se ela já estava em outro, sai de lá.
	var previous := get_tile_of(unit)
	if previous != Vector2i(-1, -1):
		if previous == tile:
			return
		remove_unit(previous)
	units[tile] = unit
	unit.tree_exited.connect(_on_unit_tree_exited.bind(unit, tile))
	unit_grid_changed.emit()


func remove_unit(tile: Vector2i) -> void:
	var unit := units[tile] as Node
	
	if not unit:
		return
	
	unit.tree_exited.disconnect(_on_unit_tree_exited)
	units[tile] = null
	unit_grid_changed.emit()


func is_tile_occupied(tile: Vector2i) -> bool:
	return units[tile] != null


func is_grid_full() -> bool:
	return units.keys().all(is_tile_occupied)


func get_first_empty_tile() -> Vector2i:
	for tile in units:
		if not is_tile_occupied(tile):
			return tile

	# no empty tile
	return Vector2i(-1, -1)


func get_all_units() -> Array[Unit]:
	var unit_array: Array[Unit] = []
	
	for unit: Unit in units.values():
		if unit:
			unit_array.append(unit)
	
	return unit_array


## Retorna o tile ocupado pela unidade, ou (-1, -1).
func get_tile_of(unit: Node) -> Vector2i:
	for tile: Vector2i in units:
		if units[tile] == unit:
			return tile
	return Vector2i(-1, -1)


func is_tile_in_bounds(tile: Vector2i) -> bool:
	return units.has(tile)


func get_all_occupied_tiles() -> Array[Vector2i]:
	var tile_array: Array[Vector2i] = []
	
	for tile: Vector2i in units.keys():
		if units[tile]:
			tile_array.append(tile)
	
	return tile_array


func _on_unit_tree_exited(unit: Node, tile: Vector2i) -> void:
	if unit.is_queued_for_deletion():
		units[tile] = null
		unit_grid_changed.emit()
