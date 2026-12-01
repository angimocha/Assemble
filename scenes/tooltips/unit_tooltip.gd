class_name UnitTooltip
extends VBoxContainer

const INFO_WIDTH := 300.0
## Espaço entre as seções (composições / atributos / habilidade / passiva).
const SECTION_GAP := 5

@export var stats: UnitStats:
	set(value):
		stats = value

		if stats and is_node_ready():
			tier_icon.stats = stats
			health_bar.stats = stats
			mana_bar.stats = stats
			unit_name.text = stats.name
			if not stats.changed.is_connected(_on_stats_changed):
				stats.changed.connect(_on_stats_changed)
			_on_stats_changed()
			_update_info()

@export var item_handler: ItemHandler:
	set(value):
		item_handler = value

		if item_handler and is_node_ready():
			if not item_handler.items_changed.is_connected(_on_items_changed):
				item_handler.items_changed.connect(_on_items_changed)
			_on_items_changed()

## Se verdadeiro, clicar num item o remove (volta para o inventário).
var items_removable := false
## Chamado com o Item removido.
var on_item_removed: Callable

@onready var tier_icon: TierIcon = %TierIcon
@onready var unit_name: Label = %UnitName
@onready var health_bar: HealthBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var mana_bar: ManaBar = %ManaBar
@onready var mana_label: Label = %ManaLabel
@onready var item_container: HBoxContainer = %ItemContainer

var sections_box: VBoxContainer
var item_hint: Label


func _ready() -> void:
	sections_box = VBoxContainer.new()
	sections_box.add_theme_constant_override("separation", SECTION_GAP)
	sections_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sections_box)
	move_child(sections_box, item_container.get_index())

	item_hint = Label.new()
	item_hint.text = "clique num item para remove-lo"
	item_hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	item_hint.visible = false
	add_child(item_hint)

	for i: int in item_container.get_child_count():
		var item_ui := item_container.get_child(i) as ItemUI
		item_ui.clicked.connect(_on_item_clicked.bind(i))

	stats = self.stats
	item_handler = self.item_handler


func _on_stats_changed() -> void:
	health_label.text = "%s/%s" % [stats.health, stats.get_max_health()]
	mana_label.text = "%s/%s" % [stats.mana, stats.max_mana]


## Cada seção vira um bloco separado por um pequeno espaço.
func _update_info() -> void:
	for child in sections_box.get_children():
		child.queue_free()

	var trait_names := Trait.get_trait_names(stats.traits)
	if not trait_names.is_empty():
		_add_section("[color=#fafa82]%s[/color]" % "  |  ".join(trait_names))

	var attributes: PackedStringArray = [
		"Dano %s   Vel. ataque %s   Alcance %s   Armadura %s" % [
			stats.get_attack_damage(), snappedf(stats.attack_speed, 0.01), stats.attack_range, stats.armor],
	]
	var tags: PackedStringArray = []
	if stats.overheat:
		tags.append("[color=#ff8a3d]Superaquecimento[/color]")
	if stats.loose_connection:
		tags.append("[color=#fff35c]Solda Fria[/color]")
	if stats.immobile:
		tags.append("Imovel")
	if stats.displacement_immune:
		tags.append("Inabalavel")
	if not tags.is_empty():
		attributes.append("  |  ".join(tags))
	_add_section("\n".join(attributes))

	if stats.ability_name:
		_add_section("[color=#9fd3ff]HABILIDADE: %s[/color]  [color=#8a8f98](%s de mana)[/color]\n%s" % [
			stats.ability_name, stats.max_mana, stats.get_ability_description()])
	if stats.passive_name:
		_add_section("[color=#7dff8a]PASSIVA: %s[/color]\n%s" % [stats.passive_name, stats.get_passive_description()])


func _add_section(bbcode: String) -> void:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.custom_minimum_size = Vector2(INFO_WIDTH, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("line_separation", 0)
	label.text = bbcode
	sections_box.add_child(label)


func _on_items_changed() -> void:
	var has_items := false
	for i: int in item_container.get_child_count():
		var item_ui := item_container.get_child(i) as ItemUI
		var item: Item = null
		if i < item_handler.equipped_items.size():
			item = item_handler.equipped_items[i]
		item_ui.item = item
		has_items = has_items or item != null
	if item_hint:
		item_hint.visible = items_removable and has_items


func _on_item_clicked(index: int) -> void:
	if not items_removable or not item_handler:
		return
	var item := item_handler.remove_item_at(index)
	if item and on_item_removed.is_valid():
		on_item_removed.call(item)
