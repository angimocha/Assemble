class_name MenuIDE
extends Control
## Menu principal com visual de IDE (estilo editor de codigo escuro).
## Toda a interface e montada por codigo em _ready().

const FONT = preload("res://assets/font/m5x7.ttf")
const ICON = preload("res://icon.png")
const ARENA_SCENE := "res://scenes/arena/arena.tscn"
const UNIT_POOL := preload("res://data/unit_pool/unit_pool.tres")
const FS := 16
const INDENT_PX := 12

const C_BG := Color("#1e1e1e")
const C_SIDE := Color("#252526")
const C_ACT := Color("#333333")
const C_TITLE := Color("#323233")
const C_MENUBAR := Color("#3c3c3c")
const C_TAB_OFF := Color("#2d2d2d")
const C_STATUS := Color("#007acc")
const C_LINE_NUM := Color("#858585")
const C_TEXT := Color("#d4d4d4")
const C_SEL := Color("#37373d")
const C_HOVER := Color("#094771")
const C_BLUE := Color("#569cd6")
const C_BORDER := Color("#3c3c3c")

var _open_tabs: Array[String] = []
var _current := ""
var _tabs_box: HBoxContainer
var _lines_box: VBoxContainer
var _minimap_box: VBoxContainer
var _status_lang: Label
var _status_pos: Label
var _side_buttons: Dictionary = {}
var _term_lines: Array[RichTextLabel] = []
var _cursor_label: RichTextLabel
var _cursor_on := true
var _comment_label: RichTextLabel
var _tree_groups: Dictionary = {}
var _tree_group_buttons: Dictionary = {}
const CURSOR_BASE := "[color=#6a9955]>[/color] pronto. pressione [color=#dcdcaa]ENTER[/color] para jogar "


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = C_BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	root.add_child(_build_title_bar())
	root.add_child(_build_menu_bar())

	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 0)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(middle)
	middle.add_child(_build_activity_bar())
	middle.add_child(_build_sidebar())

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(right)
	right.add_child(_build_tabs())
	right.add_child(_build_editor())
	right.add_child(_build_terminal())

	root.add_child(_build_status_bar())

	_open_file("main.gd")
	_play_terminal()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_play()


# ---------------------------------------------------------------- helpers

func _style(color: Color, top_border := 0, border_color := C_BORDER) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_width_top = top_border
	sb.border_color = border_color
	return sb


func _label(text: String, color := C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", FS)
	l.add_theme_color_override("font_color", color)
	return l


func _rich(bb: String) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_override("normal_font", FONT)
	r.add_theme_font_size_override("normal_font_size", FS)
	r.add_theme_color_override("default_color", C_TEXT)
	r.add_theme_constant_override("line_separation", 0)
	r.text = bb
	return r


func _button(text: String, color: Color, hover_bg := C_SEL, margin := 4) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", FS)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(color_name, color)
	var normal := _style(Color(0, 0, 0, 0))
	normal.content_margin_left = margin
	normal.content_margin_right = margin
	var hover := _style(hover_bg)
	hover.content_margin_left = margin
	hover.content_margin_right = margin
	for state in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	return b


func _margin(child: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(child)
	return m


func _spacer(w: int = 0, expand := false) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(w, 0)
	if expand:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s


# cores de sintaxe (BBCode)
func _c(hex: String, t: String) -> String:
	return "[color=%s]%s[/color]" % [hex, t]

func _kw(t: String) -> String: return _c("#569cd6", t)
func _st(t: String) -> String: return _c("#ce9178", t)
func _fn(t: String) -> String: return _c("#dcdcaa", t)
func _ty(t: String) -> String: return _c("#4ec9b0", t)
func _cm(t: String) -> String: return _c("#6a9955", t)
func _vr(t: String) -> String: return _c("#9cdcfe", t)
func _nm(t: String) -> String: return _c("#b5cea8", t)


# ---------------------------------------------------------------- partes da janela

func _build_title_bar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(C_TITLE))
	p.custom_minimum_size = Vector2(0, 18)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	p.add_child(h)

	h.add_child(_spacer(5))
	var icon := TextureRect.new()
	icon.texture = ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(12, 12)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)

	h.add_child(_spacer(0, true))
	h.add_child(_label("main.gd - ASSEMBLE - IDE", Color("#cccccc")))
	h.add_child(_spacer(0, true))

	for entry in [["-", Color("#505050")], ["o", Color("#505050")], ["x", Color("#e81123")]]:
		var wb := _button(entry[0], Color("#cccccc"), entry[1], 6)
		wb.custom_minimum_size = Vector2(20, 0)
		wb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if entry[0] == "x":
			wb.pressed.connect(get_tree().quit)
		h.add_child(wb)
	return p


func _build_menu_bar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(C_MENUBAR))
	p.custom_minimum_size = Vector2(0, 16)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	p.add_child(h)
	for item in ["Arquivo", "Editar", "Selecao", "Ver", "Terminal", "Ajuda"]:
		var b := _button(item, Color("#cccccc"), Color("#505050"), 6)
		if item == "Ajuda":
			b.pressed.connect(_open_file.bind("sobre.md"))
		h.add_child(b)
	h.add_child(_spacer(0, true))
	var run := _button("▶  RUN", Color.WHITE, Color("#16833b"), 12)
	run.custom_minimum_size = Vector2(76, 0)
	run.add_theme_stylebox_override("normal", _style(Color("#16833b")))
	run.add_theme_stylebox_override("hover", _style(Color("#20a34d")))
	run.pressed.connect(_play)
	h.add_child(run)
	return p


func _build_activity_bar() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(24, 0)
	p.add_theme_stylebox_override("panel", _style(C_ACT))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(_margin(v, 0, 8, 0, 0))
	for i in 4:
		var c := CenterContainer.new()
		c.custom_minimum_size = Vector2(24, 12)
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(10, 10)
		r.color = Color("#ffffff") if i == 0 else Color("#858585")
		c.add_child(r)
		v.add_child(c)
	return p


func _build_sidebar() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(190, 0)
	p.add_theme_stylebox_override("panel", _style(C_SIDE))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)

	v.add_child(_margin(_label("EXPLORADOR", Color("#bbbbbb")), 8, 5, 0, 5))
	v.add_child(_margin(_label("▾  ASSEMBLE", Color.WHITE), 7, 2, 0, 2))
	_add_tree_group(v, "Lobby", "lobby", [
		["Visao geral", "overview", true, "Visão geral desbloqueada: aqui ficam os módulos disponíveis para iniciar a experiência."],
		["Personagens", "characters", true, "Personagens desbloqueados: consulte as unidades e suas classes no arquivo personagens.json."],
		["Arquivos", "files", true, "Arquivos do projeto: scripts, dados e documentação do ASSEMBLE."]
	], true)
	_add_tree_group(v, "Desenvolvimento", "dev", [
		["Editor de codigo", "editor", true, "Editor desbloqueado: visualize os arquivos do projeto e explore as funções disponíveis."],
		["Console", "console", true, "Console desbloqueado: acompanhe as mensagens de inicialização e execução."]
	], false)
	_add_tree_group(v, "Extras", "extras", [
		["Conquistas", "achievements", false, "Este submenu ainda está bloqueado. Continue jogando para desbloquear este conteúdo."],
		["Laboratorio", "lab", false, "Laboratório bloqueado: este recurso ainda não está disponível."]
	], false)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	v.add_child(_margin(_label("COMENTARIOS", Color("#bbbbbb")), 8, 4, 0, 3))
	_comment_label = _rich("[color=#6a9955]//[/color] Clique em um item desbloqueado para ver seus comentários.")
	_comment_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comment_label.custom_minimum_size = Vector2(0, 64)
	v.add_child(_margin(_comment_label, 8, 0, 8, 8))
	return p


func _add_tree_group(parent: VBoxContainer, title: String, id: String, items: Array, expanded: bool) -> void:
	var branch := _button(("▾  " if expanded else "▸  ") + title, Color.WHITE, C_SEL, 8)
	branch.custom_minimum_size = Vector2(0, 19)
	parent.add_child(branch)
	var children := VBoxContainer.new()
	children.add_theme_constant_override("separation", 0)
	children.visible = expanded
	parent.add_child(children)
	_tree_groups[id] = children
	_tree_group_buttons[id] = branch
	branch.pressed.connect(_toggle_tree_group.bind(id, title))
	for item in items:
		var caption: String = ("◇  " if item[2] else "🔒  ") + str(item[0])
		_add_tree_item(children, caption, item[1], 20, item[2], item[3])


func _toggle_tree_group(id: String, title: String) -> void:
	var children: VBoxContainer = _tree_groups[id]
	children.visible = not children.visible
	_tree_group_buttons[id].text = ("▾  " if children.visible else "▸  ") + title


func _add_tree_item(parent: VBoxContainer, caption: String, id: String, indent: int, unlocked: bool, comment: String) -> void:
	var color := Color("#cccccc") if unlocked else Color("#777777")
	var b := _button(caption, color, C_SEL if unlocked else Color("#292929"), indent)
	b.custom_minimum_size = Vector2(0, 18)
	b.disabled = not unlocked
	if unlocked:
		b.pressed.connect(_show_comment.bind(comment, id))
	parent.add_child(b)


func _show_comment(comment: String, id: String) -> void:
	if _comment_label:
		_comment_label.text = "[color=#6a9955]// %s[/color]\n%s" % [id, comment]
	if id == "characters":
		_open_file("personagens.json")
	elif id == "editor":
		_open_file("main.gd")
	elif id == "files":
		_open_file("sobre.md")


func _add_side_file(parent: VBoxContainer, file_name: String, indent: int) -> void:
	var b := _button(file_name, Color("#cccccc"), C_SEL, indent)
	b.pressed.connect(_open_file.bind(file_name))
	_side_buttons[file_name] = b
	parent.add_child(b)


func _build_tabs() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(C_SIDE))
	p.custom_minimum_size = Vector2(0, 16)
	_tabs_box = HBoxContainer.new()
	_tabs_box.add_theme_constant_override("separation", 1)
	p.add_child(_tabs_box)
	return p


func _build_editor() -> Control:
	# ScrollContainer sem barra: impede que o conteudo empurre o layout
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(h)

	_lines_box = VBoxContainer.new()
	_lines_box.add_theme_constant_override("separation", 0)
	_lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_margin(_lines_box, 0, 4, 0, 0))
	h.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_minimap_box = VBoxContainer.new()
	_minimap_box.add_theme_constant_override("separation", 2)
	_minimap_box.custom_minimum_size = Vector2(36, 0)
	h.add_child(_margin(_minimap_box, 4, 6, 4, 0))
	return scroll


func _build_terminal() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 72)
	p.add_theme_stylebox_override("panel", _style(C_BG, 1, C_BORDER))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(_margin(v, 8, 2, 8, 0))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 14)
	tabs.add_child(_label("PROBLEMAS", Color("#858585")))
	tabs.add_child(_label("SAIDA", Color("#858585")))
	tabs.add_child(_label("TERMINAL", Color("#ffffff")))
	v.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lines)

	var texts := [
		"[color=#6a9955]$[/color] godot --run assemble",
		"[color=#6a9955]>[/color] carregando unidades ........ [color=#4ec9b0][lb]ok[rb][/color]",
		"[color=#6a9955]>[/color] 18 unidades, 10 composições carregadas",
	]
	for t in texts:
		var r := _rich(t)
		lines.add_child(r)
		_term_lines.append(r)
	_cursor_label = _rich(CURSOR_BASE + "_")
	lines.add_child(_cursor_label)
	_term_lines.append(_cursor_label)

	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_blink_cursor)
	add_child(timer)
	return p


func _build_status_bar() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 14)
	p.add_theme_stylebox_override("panel", _style(C_STATUS))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(_spacer(6))
	h.add_child(_label("main", Color.WHITE))
	h.add_child(_label("0 erros", Color.WHITE))
	h.add_child(_label("0 avisos", Color.WHITE))
	h.add_child(_spacer(0, true))
	_status_pos = _label("Ln 1, Col 1", Color.WHITE)
	h.add_child(_status_pos)
	h.add_child(_label("UTF-8", Color.WHITE))
	_status_lang = _label("GDScript", Color.WHITE)
	h.add_child(_status_lang)
	h.add_child(_label("Godot 4", Color.WHITE))
	h.add_child(_spacer(6))
	return p


# ---------------------------------------------------------------- conteudo dos arquivos

func _file_lines(file_name: String) -> Array:
	var a: Array = []
	match file_name:
		"main.gd":
			a.append({"i": 0, "t": _cm("# ASSEMBLE v0.4 - auto battler de robos e linguagens")})
			a.append({"i": 0, "t": _cm("# Pressione ENTER para jogar")})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": _kw("extends") + " " + _ty("Control")})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": _kw("const") + " " + _vr("TITULO") + " = " + _st("\"ASSEMBLE\"")})
			a.append({"i": 0, "t": _kw("const") + " " + _vr("UNIDADES") + " = " + _nm("4")})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": _kw("func") + " " + _fn("menu") + "():"})
			a.append({"i": 1, "a": "jogar()", "c": "# inicia a partida", "id": "play"})
			a.append({"i": 1, "a": "personagens()", "c": "# abre personagens.json", "id": "chars"})
			a.append({"i": 1, "a": "sobre()", "c": "# abre sobre.md", "id": "about"})
			a.append({"i": 1, "a": "sair()", "c": "# fecha o jogo", "id": "quit"})
		"personagens.json":
			var units := []
			for unit_stats: UnitStats in UNIT_POOL.available_units:
				units.append([unit_stats.name] + Array(Trait.get_trait_names(unit_stats.traits)))
			a.append({"i": 0, "t": "{"})
			a.append({"i": 1, "t": _vr("\"unidades\"") + ": [lb]"})
			for u in units:
				a.append({"i": 2, "t": "{" + _vr("\"nome\"") + ": " + _st("\"%s\"" % u[0]) + ","})
				var classes: PackedStringArray = []
				for c in u.slice(1):
					classes.append(_st("\"%s\"" % c))
				a.append({"i": 3, "t": _vr("\"classes\"") + ": [lb]" + ", ".join(classes) + "[rb]},"})
			a.append({"i": 1, "t": "[rb]"})
			a.append({"i": 0, "t": "}"})
		"sobre.md":
			a.append({"i": 0, "t": _kw("# ASSEMBLE")})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": "Auto battler com tema de computacao e robotica."})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": _kw("## Como jogar")})
			a.append({"i": 0, "t": _st("-") + " Compre unidades na loja"})
			a.append({"i": 0, "t": _st("-") + " Posicione no tabuleiro"})
			a.append({"i": 0, "t": _st("-") + " Clique em iniciar batalha"})
			a.append({"i": 0, "t": _st("-") + " Derrote o " + _ty("Malware")})
			a.append({"i": 0, "t": _st("-") + " Venda unidades em " + _fn("Vender")})
	return a


func _language_of(file_name: String) -> String:
	if file_name.ends_with(".gd"):
		return "GDScript"
	if file_name.ends_with(".json"):
		return "JSON"
	return "Markdown"


# ---------------------------------------------------------------- abrir / renderizar

func _open_file(file_name: String) -> void:
	if not _open_tabs.has(file_name):
		_open_tabs.append(file_name)
	_current = file_name
	_refresh_tabs()
	_refresh_sidebar()
	_render_file()
	_status_lang.text = _language_of(file_name)


func _refresh_sidebar() -> void:
	for f in _side_buttons.keys():
		var b: Button = _side_buttons[f]
		var sel: bool = f == _current
		var sb := _style(C_SEL if sel else Color(0, 0, 0, 0))
		sb.content_margin_left = 28 if f != "sobre.md" else 16
		b.add_theme_stylebox_override("normal", sb)
		var col := Color("#ffffff") if sel else Color("#cccccc")
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(color_name, col)


func _refresh_tabs() -> void:
	for c in _tabs_box.get_children():
		_tabs_box.remove_child(c)
		c.queue_free()
	for f in _open_tabs:
		var active: bool = f == _current
		var b := _button(f, Color("#ffffff") if active else Color("#969696"), Color("#2a2d2e"), 8)
		b.custom_minimum_size = Vector2(0, 16)
		var sb := _style(C_BG if active else C_TAB_OFF, 1 if active else 0, C_BLUE)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		b.add_theme_stylebox_override("normal", sb)
		b.pressed.connect(_open_file.bind(f))
		_tabs_box.add_child(b)


func _render_file() -> void:
	for c in _lines_box.get_children():
		_lines_box.remove_child(c)
		c.queue_free()
	var lines := _file_lines(_current)
	var n := 1
	for line in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.custom_minimum_size = Vector2(0, 15)
		var num := _label(str(n), C_LINE_NUM)
		num.custom_minimum_size = Vector2(28, 0)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(num)
		row.add_child(_spacer(10 + int(line["i"]) * INDENT_PX))
		if line.has("a"):
			var b := _button(line["a"], Color("#dcdcaa"), C_HOVER, 3)
			b.custom_minimum_size = Vector2(88, 0)
			b.pressed.connect(_on_action.bind(line["id"]))
			row.add_child(b)
			row.add_child(_rich(_cm(line["c"])))
		else:
			row.add_child(_rich(line["t"]))
		_lines_box.add_child(row)
		n += 1
	_status_pos.text = "Ln %d, Col 1" % lines.size()
	_render_minimap(lines.size())


func _render_minimap(count: int) -> void:
	for c in _minimap_box.get_children():
		_minimap_box.remove_child(c)
		c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = _current.hash()
	var palette := [Color("#569cd6"), Color("#ce9178"), Color("#dcdcaa"), Color("#6a9955"), Color("#9cdcfe")]
	for i in count:
		var bar := ColorRect.new()
		var col: Color = palette[rng.randi() % palette.size()]
		col.a = 0.55
		bar.color = col
		bar.custom_minimum_size = Vector2(rng.randi_range(8, 28), 2)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_minimap_box.add_child(bar)


# ---------------------------------------------------------------- acoes

func _on_action(id: String) -> void:
	match id:
		"play":
			_play()
		"chars":
			_open_file("personagens.json")
		"about":
			_open_file("sobre.md")
		"quit":
			get_tree().quit()


func _play() -> void:
	get_tree().change_scene_to_file(ARENA_SCENE)


func _play_terminal() -> void:
	for l in _term_lines:
		l.hide()
	var tw := create_tween()
	for l in _term_lines:
		tw.tween_interval(0.35)
		tw.tween_callback(l.show)


func _blink_cursor() -> void:
	_cursor_on = not _cursor_on
	_cursor_label.text = CURSOR_BASE + ("_" if _cursor_on else " ")
