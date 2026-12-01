class_name RunMapUI
extends Control
## Mapa da run (overlay). Andares da esquerda para a direita; os nós
## disponíveis piscam e podem ser clicados.

signal node_chosen(id: int)

const ICON_BATTLE := preload("res://assets/sprites/start_battle.png")
const ICON_ELITE := preload("res://assets/sprites/warning.png")
const ICON_SHOP := preload("res://assets/sprites/gold.png")
const ITEMS_SHEET := preload("res://assets/sprites/items.png")
const MONSTERS_SHEET := preload("res://assets/sprites/monsters.png")
const NODE_SIZE := Vector2(26, 26)
const MAP_RECT := Rect2(36, 46, 568, 236)

var nodes: Array[RunNode] = []
var available: Array[int] = []
var current_id := -1
var choosing := false

var _canvas: Control
var _title: Label
var _close_button: Button
var _buttons := {}
var _pulse := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.08, 0.93)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_title = Label.new()
	_title.position = Vector2(12, 8)
	_title.add_theme_color_override("font_color", Color("fafa82"))
	add_child(_title)

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_edges)
	add_child(_canvas)

	var legend := RichTextLabel.new()
	legend.bbcode_enabled = true
	legend.fit_content = true
	legend.scroll_active = false
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.position = Vector2(12, 300)
	legend.size = Vector2(616, 50)
	legend.add_theme_constant_override("line_separation", 3)
	legend.text = "[color=#aaaaaa]Batalha[/color]     [color=#ff8a3d]Elite[/color]     [color=#c07dff]? Evento[/color]     [color=#ffd700]Loja[/color]     [color=#7dff8a]Descanso[/color]     [color=#ff6b6b]Chefe[/color]\n[color=#8a8f98]Dica: passe o mouse sobre um no para ver o que ele oferece.[/color]"
	add_child(legend)

	_close_button = Button.new()
	_close_button.text = "Fechar mapa"
	_close_button.position = Vector2(540, 6)
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.pressed.connect(hide)
	add_child(_close_button)


func _process(delta: float) -> void:
	if not visible or not choosing:
		return
	_pulse += delta * 4.0
	var glow := 0.75 + 0.25 * sin(_pulse)
	for id: int in available:
		if _buttons.has(id):
			(_buttons[id] as Button).modulate = Color(glow, glow, glow * 0.6 + 0.4)


## Mostra o mapa. `choose` = o jogador precisa escolher o próximo nó.
func show_map(new_nodes: Array[RunNode], new_available: Array[int], new_current: int, choose: bool, hp_text := "") -> void:
	nodes = new_nodes
	available = new_available
	current_id = new_current
	choosing = choose
	_title.text = ("Ato 1 - escolha o proximo no" if choose else "Ato 1 - mapa da run") + ("   " + hp_text if hp_text else "")
	_close_button.visible = not choose
	_rebuild()
	visible = true


func _node_position(node: RunNode) -> Vector2:
	var floors := 1
	var lanes := 1
	for n in nodes:
		floors = maxi(floors, n.floor_index + 1)
		lanes = maxi(lanes, n.lane + 1)
	var x := MAP_RECT.position.x + MAP_RECT.size.x * node.floor_index / float(maxi(floors - 1, 1))
	var y := MAP_RECT.position.y + MAP_RECT.size.y * node.lane / float(maxi(lanes - 1, 1))
	return Vector2(x, y)


func _rebuild() -> void:
	for button in _buttons.values():
		button.queue_free()
	_buttons.clear()
	for node in nodes:
		var button := Button.new()
		button.custom_minimum_size = NODE_SIZE
		button.size = NODE_SIZE
		button.position = _node_position(node) - NODE_SIZE / 2.0
		button.focus_mode = Control.FOCUS_NONE
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.tooltip_text = "%s  -  andar %s\n\n%s" % [node.get_type_name().to_upper(), node.floor_index + 1, RunNode.TYPE_HINTS[node.type]]
		_style_node_button(button, node)
		var is_available := choosing and available.has(node.id)
		button.disabled = not is_available
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_available else Control.CURSOR_ARROW
		if node.visited and node.id != current_id:
			button.modulate = Color(1, 1, 1, 0.35)
		elif not is_available and node.id != current_id:
			button.modulate = Color(1, 1, 1, 0.75)
		button.pressed.connect(_on_node_pressed.bind(node.id))
		add_child(button)
		_buttons[node.id] = button
	_canvas.queue_redraw()


func _style_node_button(button: Button, node: RunNode) -> void:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(13)
	style.set_border_width_all(2)
	style.bg_color = Color(0.12, 0.12, 0.15)
	var color := Color("aaaaaa")
	match node.type:
		RunNode.Type.BATTLE:
			button.icon = ICON_BATTLE
		RunNode.Type.ELITE:
			button.icon = ICON_ELITE
			color = Color("ff8a3d")
		RunNode.Type.EVENT:
			button.text = "?"
			color = Color("c07dff")
		RunNode.Type.SHOP:
			button.icon = ICON_SHOP
			color = Color("ffd700")
		RunNode.Type.REST:
			button.icon = _atlas(ITEMS_SHEET, Vector2i(2, 9))
			color = Color("7dff8a")
		RunNode.Type.BOSS:
			button.icon = _atlas(MONSTERS_SHEET, Vector2i(1, 3))
			color = Color("ff6b6b")
	if node.id == current_id:
		style.bg_color = Color(0.2, 0.3, 0.45)
		color = Color.WHITE
	style.border_color = color
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)


func _atlas(sheet: Texture2D, coords: Vector2i) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(Vector2(coords) * 32.0, Vector2(32, 32))
	return atlas


func _draw_edges() -> void:
	var by_id := {}
	for node in nodes:
		by_id[node.id] = node
	for node in nodes:
		for child_id in node.next:
			var child: RunNode = by_id[child_id]
			var color := Color(0.5, 0.5, 0.55, 0.6)
			if node.id == current_id and available.has(child_id):
				color = Color("fafa82")
			elif node.visited and child.visited:
				color = Color(0.4, 0.7, 1.0, 0.9)
			_canvas.draw_line(_node_position(node), _node_position(child), color, 1.0)


func _on_node_pressed(id: int) -> void:
	if choosing and available.has(id):
		choosing = false
		hide()
		node_chosen.emit(id)
