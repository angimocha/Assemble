extends CanvasLayer
## Controle global de som: um ícone de alto-falante no topo da tela que abre
## um painel com o volume geral e a opção de mutar. Fica por cima de todas as
## cenas (menu, mapa e arena) e salva a escolha em user://audio.cfg.

const SAVE_PATH := "user://audio.cfg"
const DEFAULT_VOLUME := 0.6
const FONT = preload("res://assets/font/m5x7.ttf")
const FS := 16
const BUTTON_POS := Vector2(470, 2)
const C_PANEL := Color("#252526")
const C_BORDER := Color("#569cd6")
const C_TEXT := Color("#d4d4d4")

var volume := DEFAULT_VOLUME
var muted := false

var _button: Button
var _icon: Control
var _panel: PanelContainer
var _slider: HSlider
var _percent: Label
var _mute_box: CheckBox


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_build()
	_apply()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	if volume > 0.0 and muted:
		muted = false
	_apply()
	_save()


func set_muted(value: bool) -> void:
	muted = value
	_apply()
	_save()


func toggle_mute() -> void:
	set_muted(not muted)


func _apply() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(bus, muted or volume <= 0.0)
	if _slider:
		_slider.set_value_no_signal(volume * 100.0)
		_percent.text = "%d%%" % roundi(volume * 100.0)
		_mute_box.set_pressed_no_signal(muted)
		_icon.queue_redraw()


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		volume = clampf(float(cfg.get_value("audio", "volume", DEFAULT_VOLUME)), 0.0, 1.0)
		muted = bool(cfg.get_value("audio", "muted", false))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "muted", muted)
	cfg.save(SAVE_PATH)


func _style(color: Color, border := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_border_width_all(border)
	s.border_color = C_BORDER
	s.set_content_margin_all(4)
	return s


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", FS)
	l.add_theme_color_override("font_color", C_TEXT)
	return l


func _build() -> void:
	_button = Button.new()
	_button.position = BUTTON_POS
	_button.size = Vector2(20, 14)
	_button.focus_mode = Control.FOCUS_NONE
	_button.tooltip_text = "Som"
	_button.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0.45)))
	_button.add_theme_stylebox_override("hover", _style(Color("#37373d")))
	_button.add_theme_stylebox_override("pressed", _style(Color("#094771")))
	_button.pressed.connect(_toggle_panel)
	add_child(_button)

	_icon = Control.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon.draw.connect(_draw_icon)
	_button.add_child(_icon)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style(C_PANEL, 1))
	_panel.visible = false
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_child(_label("Volume"))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	_percent = _label("")
	top.add_child(_percent)
	box.add_child(top)

	_slider = HSlider.new()
	_slider.min_value = 0
	_slider.max_value = 100
	_slider.step = 5
	_slider.custom_minimum_size = Vector2(110, 12)
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.value_changed.connect(func(v: float) -> void: set_volume(v / 100.0))
	box.add_child(_slider)

	_mute_box = CheckBox.new()
	_mute_box.text = "Mudo"
	_mute_box.focus_mode = Control.FOCUS_NONE
	_mute_box.add_theme_font_override("font", FONT)
	_mute_box.add_theme_font_size_override("font_size", FS)
	_mute_box.add_theme_color_override("font_color", C_TEXT)
	_mute_box.add_theme_color_override("font_hover_color", Color.WHITE)
	_mute_box.add_theme_color_override("font_pressed_color", C_TEXT)
	_mute_box.toggled.connect(set_muted)
	box.add_child(_mute_box)


func _toggle_panel() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_panel.reset_size()
		var x := BUTTON_POS.x + _button.size.x - _panel.size.x
		_panel.position = Vector2(x, BUTTON_POS.y + _button.size.y + 2)


func _input(event: InputEvent) -> void:
	# Fecha o painel ao clicar fora dele.
	if not _panel.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		var pos: Vector2 = event.position
		if not _panel.get_global_rect().has_point(pos) and not _button.get_global_rect().has_point(pos):
			_panel.visible = false


func _draw_icon() -> void:
	var off := muted or volume <= 0.0
	var c := Color("#e81123") if off else Color.WHITE
	var o := Vector2(4, 3)
	# alto-falante
	_icon.draw_rect(Rect2(o + Vector2(0, 3), Vector2(3, 4)), c)
	_icon.draw_colored_polygon(PackedVector2Array([o + Vector2(3, 3), o + Vector2(6, 0), o + Vector2(6, 10), o + Vector2(3, 7)]), c)
	if off:
		_icon.draw_line(o + Vector2(8, 2), o + Vector2(12, 8), c, 1.0)
		_icon.draw_line(o + Vector2(12, 2), o + Vector2(8, 8), c, 1.0)
	else:
		_icon.draw_line(o + Vector2(8, 3), o + Vector2(8, 7), c, 1.0)
		if volume > 0.5:
			_icon.draw_line(o + Vector2(10, 1), o + Vector2(10, 9), c, 1.0)
