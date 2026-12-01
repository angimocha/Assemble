@tool
class_name BenchItem
extends Area2D
## Item no inventário. Arraste para uma unidade para equipar/montar.
## Enquanto arrasta, uma prévia mostra o resultado: sobre uma unidade
## (o que acontece ao soltar) ou sobre outro componente (qual item os dois formam).

const ITEM_DB := preload("res://data/items/item_db.tres")
const ITEMS_LAYER := 16
const PREVIEW_WIDTH := 220.0

@export var item: Item : set = _set_item

@onready var packed_sprite_2d: PackedSprite2D = $PackedSprite2D
@onready var drag_and_drop: DragAndDrop = $DragAndDrop

var hovered_unit: Area2D
var hovered_item: BenchItem
var _preview: PanelContainer
var _preview_label: RichTextLabel
var _preview_key := ""


func _ready() -> void:
	if not Engine.is_editor_hint():
		area_entered.connect(_on_area_entered)
		area_exited.connect(_on_area_exited)
		drag_and_drop.drag_started.connect(_on_drag_started)
		drag_and_drop.drag_canceled.connect(_on_drag_canceled)
		drag_and_drop.dropped.connect(_on_dropped)
		input_event.connect(_on_input_event)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not drag_and_drop.dragging:
		return
	_update_preview()


func _get_tooltip() -> DetailedTooltip:
	var new_tooltip := TooltipHandler.DETAILED_TOOLTIP.instantiate() as DetailedTooltip
	var data := new_tooltip.DetailedTooltipData.new()
	data.texture = packed_sprite_2d.get_texture_as_atlas()
	data.title = item.name
	data.description = ITEM_DB.describe(item)
	data.min_size_x = 230.0
	new_tooltip.tooltip_data = data
	return new_tooltip


func _set_item(new_item: Item) -> void:
	item = new_item

	if new_item == null or not is_instance_valid(drag_and_drop):
		return

	packed_sprite_2d.coordinates = item.sprite_coordinates


# ------------------------------------------------------------ prévia ao arrastar

## Texto da prévia para o que está embaixo do item agora ("" = nada).
func _preview_text() -> String:
	if is_instance_valid(hovered_unit) and hovered_unit.get("item_handler"):
		var handler: ItemHandler = hovered_unit.item_handler
		var unit_name: String = hovered_unit.stats.name
		var recipe := ITEM_DB.get_recipe_for_new_item(handler.equipped_items, item)
		if recipe and recipe.result:
			var other := recipe.get_other_source_item(item)
			return "[color=#fafa82]Monta: %s[/color]\n%s + %s\n[color=#cfcfcf]%s[/color]" % [
				recipe.result.name, item.name, other.name, recipe.result.description]
		if handler.has_free_slot():
			return "[color=#7dff8a]Equipar em %s[/color]" % unit_name
		return "[color=#ff6b6b]%s ja tem 3 itens[/color]" % unit_name
	if is_instance_valid(hovered_item) and hovered_item.item:
		var recipe := ITEM_DB.get_recipe_for(item, hovered_item.item)
		if recipe:
			return "[color=#fafa82]%s + %s = %s[/color]\n[color=#cfcfcf]%s[/color]\n[color=#8a8f98]Solte os dois na mesma unidade para montar.[/color]" % [
				item.name, hovered_item.item.name, recipe.result.name, recipe.result.description]
		return "[color=#8a8f98]Estes itens nao se combinam.[/color]"
	return ""


func _update_preview() -> void:
	var text := _preview_text()
	if text == _preview_key:
		return
	_preview_key = text
	if text.is_empty():
		if _preview:
			_preview.visible = false
		return
	if not _preview:
		_build_preview()
	_preview_label.text = text
	_preview.reset_size()
	_preview.visible = true
	_keep_preview_on_screen.call_deferred()


## Abre a prévia para cima/esquerda quando ela passaria da borda da tela.
func _keep_preview_on_screen() -> void:
	if not _preview or not _preview.visible:
		return
	_preview.reset_size()
	var screen := get_viewport_rect().size
	var size := _preview.size
	var offset := Vector2(18, -10)
	var top_left := global_position + offset
	if top_left.y + size.y > screen.y - 2:
		offset.y = -size.y - 6
	if top_left.x + size.x > screen.x - 2:
		offset.x = -size.x - 6
	_preview.position = offset


func _build_preview() -> void:
	_preview = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.05, 0.94)
	style.border_color = Color("fafa82")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	_preview.add_theme_stylebox_override("panel", style)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.position = Vector2(18, -10)
	_preview.z_index = 100
	_preview_label = RichTextLabel.new()
	_preview_label.bbcode_enabled = true
	_preview_label.fit_content = true
	_preview_label.scroll_active = false
	_preview_label.custom_minimum_size = Vector2(PREVIEW_WIDTH, 0)
	_preview_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.add_child(_preview_label)
	add_child(_preview)


func _hide_preview() -> void:
	_preview_key = ""
	if _preview:
		_preview.visible = false


# ------------------------------------------------------------ eventos

func _on_area_entered(area: Area2D) -> void:
	if area is Unit or area is BattleUnit:
		hovered_unit = area
	elif area is BenchItem and area != self:
		hovered_item = area


func _on_area_exited(area: Area2D) -> void:
	if area == hovered_unit:
		hovered_unit = null
	elif area == hovered_item:
		hovered_item = null


func _on_drag_started() -> void:
	# Enquanto arrasta, também enxerga outros itens do inventário.
	collision_mask |= ITEMS_LAYER


func _end_drag() -> void:
	collision_mask &= ~ITEMS_LAYER
	hovered_item = null
	_hide_preview()


func _on_drag_canceled(starting_position: Vector2) -> void:
	_end_drag()
	global_position = starting_position


func _on_dropped(starting_position: Vector2) -> void:
	_end_drag()
	if hovered_unit:
		var item_handler: ItemHandler = hovered_unit.item_handler
		if item_handler and item_handler.add_item(item):
			queue_free()
			return

	global_position = starting_position


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event.is_action_pressed("tooltip"):
		TooltipHandler.popup.show_popup(
			_get_tooltip(),
			get_global_mouse_position()
		)
		get_viewport().set_input_as_handled()
