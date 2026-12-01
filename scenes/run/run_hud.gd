class_name RunHUD
extends Control
## Informações da run no topo da tela: vida, andar, juros previstos,
## sequência e botão do mapa.

signal map_requested

var _line1: Label
var _line2: Label
var _map_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Faixa livre entre o tabuleiro e o banco.
	var box := HBoxContainer.new()
	box.position = Vector2(160, 291)
	box.custom_minimum_size = Vector2(320, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_line1 = _make_label(box)
	_line2 = _make_label(box)
	
	_map_button = Button.new()
	_map_button.text = "Mapa"
	_map_button.position = Vector2(364, 4)
	_map_button.size = Vector2(40, 22)
	_map_button.focus_mode = Control.FOCUS_NONE
	_map_button.tooltip_text = "Ver o mapa da run"
	_map_button.pressed.connect(map_requested.emit)
	add_child(_map_button)


func _make_label(parent: Node) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func update_info(hp: int, max_hp: int, floor_text: String, interest: int, streak_text: String) -> void:
	var hp_color := "7dff8a" if hp > max_hp * 0.5 else ("ffd700" if hp > max_hp * 0.25 else "ff6b6b")
	_line1.text = "Vida %s/%s · %s" % [hp, max_hp, floor_text]
	_line1.add_theme_color_override("font_color", Color(hp_color))
	_line2.text = "Juros +%s%s" % [interest, (" · " + streak_text) if streak_text else ""]
