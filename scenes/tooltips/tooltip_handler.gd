extends CanvasLayer

const DETAILED_TOOLTIP = preload("uid://cw7klrmt8unc")
const UNIT_TOOLTIP = preload("uid://dbe7j8b23vftu")

@onready var popup: GamePopup = %Popup
@onready var popup_2: GamePopup = %Popup2
@onready var timer: Timer = $Timer

var _toast: PanelContainer
var _toast_label: Label


func _ready() -> void:
	# Aviso temporário próprio (não divide o popup com os tooltips).
	_toast = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.07, 0.92)
	style.border_color = Color("fafa82")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	_toast.add_theme_stylebox_override("panel", style)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.custom_minimum_size = Vector2(300, 0)
	_toast.add_child(_toast_label)
	add_child(_toast)
	timer.timeout.connect(func(): _toast.visible = false)


## Mostra uma mensagem curta no topo da tela por `time` segundos.
func show_timed_popup(message: String, time: float) -> void:
	_toast_label.text = message
	_toast.reset_size()
	var screen_size := get_viewport().get_visible_rect().size
	_toast.position = Vector2((screen_size.x - _toast.size.x) / 2.0, 34)
	_toast.visible = true
	timer.start(time)
