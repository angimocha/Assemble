class_name ItemHandler
extends Node

signal item_removed(item: Item)
signal items_changed

const MAX_ITEMS_HELD := 3

@export var item_db: ItemDB
@export var equipped_items: Array[Item] = []


func _ready() -> void:
	_compact()


func has_free_slot() -> bool:
	return _count() < MAX_ITEMS_HELD


## Equipa (ou combina) o item. Retorna false se não couber.
func add_item(new_item: Item) -> bool:
	if not new_item:
		return false
	# Get recipe for combining new item with an existing one
	var recipe := item_db.get_recipe_for_new_item(equipped_items, new_item) if item_db else null

	# If there's one, we combine them
	if recipe and recipe.result:
		if _combine_components(recipe, new_item):
			return true

	# If not, we try to equip the item as is
	return _try_equipping_item(new_item)


## Remove e retorna o item do espaço `idx` (os outros andam para frente).
func remove_item_at(idx: int) -> Item:
	if idx < 0 or idx >= equipped_items.size() or not equipped_items[idx]:
		return null
	var item := equipped_items[idx]
	equipped_items.remove_at(idx)
	_compact()
	item.equip_index = -1
	item_removed.emit(item)
	items_changed.emit()
	return item


## Remove e retorna todos os itens (ex.: unidade vendida ou consumida no merge).
func take_all_items() -> Array[Item]:
	var items: Array[Item] = []
	for item: Item in equipped_items:
		if item:
			item.equip_index = -1
			items.append(item)
			item_removed.emit(item)
	equipped_items.clear()
	if not items.is_empty():
		items_changed.emit()
	return items


func copy_items_to(other_handler: ItemHandler) -> void:
	other_handler.equipped_items.clear()
	for item: Item in equipped_items:
		if item:
			other_handler.equipped_items.append(item)
	other_handler._compact()


func _combine_components(recipe: ItemRecipe, new_item: Item) -> bool:
	var equipped_component := recipe.get_other_source_item(new_item)
	if not equipped_component:
		return false
	var idx := Item.find_item(equipped_items, equipped_component)
	if idx == -1:
		return false

	var old_item := equipped_items[idx]
	var result := recipe.result.duplicate() as Item
	result.equip_index = idx
	if get_parent() is Unit:
		Progress.discover_item(result)
	equipped_items[idx] = result
	old_item.equip_index = -1
	item_removed.emit(old_item)
	items_changed.emit()
	return true


func _try_equipping_item(item: Item) -> bool:
	if not has_free_slot():
		return false

	equipped_items.append(item)
	_compact()
	items_changed.emit()
	return true


func _count() -> int:
	return equipped_items.filter(func(i): return i != null).size()


## Remove buracos (null) e atualiza os índices de cada item.
func _compact() -> void:
	var items: Array[Item] = []
	for item: Item in equipped_items:
		if item:
			items.append(item)
	equipped_items = items
	for i in equipped_items.size():
		equipped_items[i].equip_index = i
