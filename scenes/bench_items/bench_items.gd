class_name BenchItems
extends Node2D
## Inventário de itens (8 espaços). Itens que não cabem ficam numa fila de
## espera e entram sozinhos quando um espaço vagar — nenhum item é perdido.

const ITEM_DB := preload("res://data/items/item_db.tres")

## Componentes aleatórios colocados ao abrir a Arena.
@export var starting_items := 2

@onready var scene_spawner: SceneSpawner = $SceneSpawner

var slots: Array[Marker2D]
## Itens esperando um espaço livre.
var pending: Array[Item] = []
var _pending_label: Label


func _ready() -> void:
	add_to_group("bench_items")
	for node: Node in get_children():
		if node is Marker2D:
			slots.append(node)

	_pending_label = Label.new()
	_pending_label.position = Vector2(-12, -18)
	_pending_label.add_theme_color_override("font_color", Fx.COLOR_ELECTRIC)
	_pending_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_pending_label.add_theme_constant_override("outline_size", 3)
	_pending_label.visible = false
	add_child(_pending_label)

	for _i: int in starting_items:
		add_new_item(ITEM_DB.components.pick_random())


## Adiciona uma cópia nova de um item (loot, loja, recompensa).
func add_new_item(template: Item) -> void:
	if template:
		add_item(template.duplicate())
		Progress.discover_item(template)


## Adiciona uma instância de item (que já pertencia a alguém).
func add_item(item: Item) -> void:
	if not item:
		return
	item.equip_index = -1
	var slot := _get_first_available_slot()
	if not slot:
		pending.append(item)
		_update_pending_label()
		TooltipHandler.show_timed_popup("Inventario cheio: item na fila (+%s)" % pending.size(), 1.5)
		return
	var bench_item := scene_spawner.spawn_scene(slot) as BenchItem
	bench_item.item = item
	bench_item.tree_exited.connect(_on_bench_item_removed, CONNECT_DEFERRED)


func add_items(items: Array) -> void:
	for item: Item in items:
		add_item(item)


func return_items_from_unit(unit: Unit) -> void:
	add_items(unit.item_handler.take_all_items())


func get_item_count() -> int:
	var count := pending.size()
	for slot: Marker2D in slots:
		count += slot.get_child_count()
	return count


func _get_first_available_slot() -> Marker2D:
	for slot: Marker2D in slots:
		if slot.get_child_count() == 0 or (slot.get_child_count() == 1 and slot.get_child(0).is_queued_for_deletion()):
			return slot
	return null


func _on_bench_item_removed() -> void:
	if not is_inside_tree():
		return
	while not pending.is_empty() and _get_first_available_slot():
		add_item(pending.pop_front())
	_update_pending_label()


func _update_pending_label() -> void:
	_pending_label.visible = not pending.is_empty()
	_pending_label.text = "+%s na fila" % pending.size()
