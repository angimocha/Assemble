class_name ChoiceDialog
extends Control
## Janela modal genérica da run: título, texto e uma lista de opções.
## Cada opção: {"text": String, "callback": Callable, "icon": Texture2D (opcional),
##              "disabled": bool (opcional), "keep_open": bool (opcional)}

const PANEL_WIDTH := 330.0

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _options: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1e1e1e")
	style.border_color = Color("007acc")
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)

	_title = Label.new()
	_title.add_theme_color_override("font_color", Color("fafa82"))
	box.add_child(_title)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_body.add_theme_constant_override("line_separation", -2)
	box.add_child(_body)

	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 3)
	box.add_child(_options)


func open(title: String, body: String, options: Array) -> void:
	_title.text = title
	_body.text = body
	_body.visible = not body.is_empty()
	for child in _options.get_children():
		child.queue_free()
	for option: Dictionary in options:
		var button := Button.new()
		button.text = option.get("text", "OK")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = option.get("disabled", false)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.custom_minimum_size = Vector2(PANEL_WIDTH, 22)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if option.has("icon") and option.icon:
			button.icon = option.icon
			button.expand_icon = true
			button.custom_minimum_size.y = 26
		button.pressed.connect(_on_option_pressed.bind(option))
		_options.add_child(button)
	visible = true


func close() -> void:
	visible = false


func _on_option_pressed(option: Dictionary) -> void:
	if not option.get("keep_open", false):
		close()
	var callback: Callable = option.get("callback", Callable())
	if callback.is_valid():
		callback.call()
