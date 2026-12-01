class_name TraitUI
extends PanelContainer
## Uma composição no painel da esquerda. A borda indica o nível ativo
## (bronze → prata → ouro). Clique (esquerdo ou direito) para ver os detalhes.

const LEVEL_COLORS: Array[Color] = [Color("cd7f32"), Color("c9d1d9"), Color("ffd700")]
const INACTIVE_BG := Color(0.08, 0.08, 0.1, 0.75)
const ACTIVE_BG := Color(0.12, 0.12, 0.16, 0.95)

@export var trait_data: Trait : set = _set_trait_data
@export var active: bool : set = _set_active

@onready var trait_icon: TextureRect = %TraitIcon
@onready var active_units_label: Label = %ActiveUnitsLabel
@onready var trait_level_labels: RichTextLabel = %TraitLevelLabels
@onready var trait_label: Label = %TraitLabel

var unique_units := 0
var _style := StyleBoxFlat.new()


func _ready() -> void:
	trait_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trait_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_style.set_corner_radius_all(2)
	_style.set_border_width_all(1)
	_style.content_margin_left = 1
	_style.content_margin_right = 1
	add_theme_stylebox_override("panel", _style)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = ""
	_refresh_style()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("tooltip") or event.is_action_pressed("select"):
		TooltipHandler.popup.show_popup(
			TraitDetail.create(trait_data, unique_units, get_tree()),
			get_global_mouse_position()
		)
		accept_event()


func update(new_unique_units: int) -> void:
	unique_units = new_unique_units
	active_units_label.text = str(unique_units)
	trait_level_labels.text = trait_data.get_levels_bbcode(unique_units)
	active = trait_data.is_active(unique_units)
	_refresh_style()


## Nível ativo (0 = inativo).
func get_active_level() -> int:
	if not trait_data:
		return 0
	return trait_data.unit_requirements.filter(func(req: int): return unique_units >= req).size()


func _refresh_style() -> void:
	var level := get_active_level()
	if level <= 0 or not trait_data:
		_style.bg_color = INACTIVE_BG
		_style.border_color = Color(0.3, 0.3, 0.35)
		return
	# O último nível é sempre ouro; os anteriores, bronze/prata.
	var max_level := trait_data.unit_requirements.size()
	var color_index := LEVEL_COLORS.size() - 1 - (max_level - level)
	_style.bg_color = ACTIVE_BG
	_style.border_color = LEVEL_COLORS[clampi(color_index, 0, LEVEL_COLORS.size() - 1)]


func _set_trait_data(value: Trait) -> void:
	trait_data = value

	if value == null or not is_instance_valid(trait_label):
		return

	trait_icon.texture = trait_data.icon
	trait_label.text = trait_data.name


func _set_active(value: bool) -> void:
	active = value
	modulate.a = 1.0 if active else 0.6
