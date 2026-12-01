class_name ChoiceDialog
extends Control
## Janela modal genérica da run: título, texto e uma lista de opções.
## Cada opção: {"text": String, "callback": Callable, "icon": Texture2D (opcional),
##              "disabled": bool (opcional), "keep_open": bool (opcional),
##              "primary": bool (opcional)}
## Opções "primary" (Continuar, Sair, Abrir o mapa...) ficam num rodapé fixo e
## colorido, sempre visível. As demais ficam numa lista com rolagem.

const PANEL_WIDTH := 340.0
## Altura máxima da lista de opções (o resto da janela precisa caber em 360 px).
const MAX_LIST_HEIGHT := 190.0

const COLOR_PANEL := Color("1e1e1e")
const COLOR_BORDER := Color("007acc")
const COLOR_OPTION := Color("2b3240")
const COLOR_OPTION_HOVER := Color("3a4a63")
const COLOR_OPTION_BORDER := Color("5a6f8f")
const COLOR_PRIMARY := Color("16833b")
const COLOR_PRIMARY_HOVER := Color("20a34d")
const COLOR_PRIMARY_BORDER := Color("7dff8a")

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _scroll: ScrollContainer
var _options: VBoxContainer
var _footer: VBoxContainer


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
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_BORDER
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

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	box.add_child(_scroll)

	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 3)
	_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_options)

	_footer = VBoxContainer.new()
	_footer.add_theme_constant_override("separation", 3)
	box.add_child(_footer)


func open(title: String, body: String, options: Array) -> void:
	_title.text = title
	_body.text = body
	_body.visible = not body.is_empty()
	for container in [_options, _footer]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()

	for option: Dictionary in options:
		var primary: bool = option.get("primary", false)
		var button := _make_button(option, primary)
		(_footer if primary else _options).add_child(button)

	_scroll.visible = _options.get_child_count() > 0
	visible = true
	_fit_list.call_deferred()


func close() -> void:
	visible = false


## Ajusta a altura da lista: cresce com o conteúdo até MAX_LIST_HEIGHT; acima disso rola.
func _fit_list() -> void:
	var content := _options.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(content, MAX_LIST_HEIGHT)
	_scroll.scroll_vertical = 0


func _make_button(option: Dictionary, primary: bool) -> Button:
	var button := Button.new()
	button.text = option.get("text", "OK")
	button.disabled = option.get("disabled", false)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(PANEL_WIDTH - 12, 24)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if option.has("icon") and option.icon:
		button.icon = option.icon
		button.add_theme_constant_override("icon_max_width", 32)
		button.custom_minimum_size.y = 28

	var bg := COLOR_PRIMARY if primary else COLOR_OPTION
	var hover := COLOR_PRIMARY_HOVER if primary else COLOR_OPTION_HOVER
	var border := COLOR_PRIMARY_BORDER if primary else COLOR_OPTION_BORDER
	button.add_theme_stylebox_override("normal", _style(bg, border))
	button.add_theme_stylebox_override("hover", _style(hover, Color.WHITE))
	button.add_theme_stylebox_override("pressed", _style(hover.darkened(0.2), Color.WHITE))
	button.add_theme_stylebox_override("disabled", _style(Color("1a1d22"), Color("3a3f47")))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color("fafa82"))
	button.add_theme_color_override("font_pressed_color", Color("fafa82"))
	button.add_theme_color_override("font_disabled_color", Color("8a8f98"))

	button.pressed.connect(_on_option_pressed.bind(option))
	return button


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _on_option_pressed(option: Dictionary) -> void:
	if not option.get("keep_open", false):
		close()
	var callback: Callable = option.get("callback", Callable())
	if callback.is_valid():
		callback.call()
