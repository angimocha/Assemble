class_name MenuIDE
extends Control
## Menu principal com visual de IDE (estilo editor de codigo escuro).
## Toda a interface e montada por codigo em _ready().

const FONT = preload("res://assets/font/m5x7.ttf")
const ICON = preload("res://icon.png")
const ARENA_SCENE := "res://scenes/arena/arena.tscn"
const UNIT_POOL := preload("res://data/unit_pool/unit_pool.tres")
const ITEM_DB := preload("res://data/items/item_db.tres")
const MENU_MUSIC := preload("res://sounds/atlasaudio-cyberpunk-music-617559.mp3")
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
	MusicPlayer.play_music(MENU_MUSIC)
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
		["Personagens", "characters", true, "Compêndio de personagens: %s/%s descobertos. Compre um personagem numa run para liberar os dados dele." % [
			Progress.known_unit_count(), UNIT_POOL.available_units.size()]],
		["Composicoes", "compositions", true, "Compêndio de composições: %s/%s desbloqueadas. Ative uma composição numa batalha para liberar os bônus." % [
			Progress.known_trait_count(), _all_traits().size()]],
		["Itens", "items", true, "Componentes e receitas: veja o que cada componente faz e qual item nasce de cada par. Já obtidos: %s/%s." % [
			Progress.known_item_count(), ITEM_DB.components.size() + ITEM_DB.combined.size()]],
		["Arquivos", "files", true, "Arquivos do projeto: scripts, dados e documentação do ASSEMBLE."]
	], true)
	_add_tree_group(v, "Desenvolvimento", "dev", [
		["Editor de codigo", "editor", true, "Editor desbloqueado: visualize os arquivos do projeto e explore as funções disponíveis."],
		["Console", "console", true, "Console desbloqueado: acompanhe as mensagens de inicialização e execução."]
	], false)
	_add_tree_group(v, "Extras", "extras", [
		["Conquistas", "achievements", Progress.get_stat("runs") > 0,
			"Histórico das suas runs: vitórias, melhor andar e coleção." if Progress.get_stat("runs") > 0
			else "Este submenu ainda está bloqueado. Jogue uma run para desbloquear."],
		["Runs anteriores", "runs", not Progress.get_history().is_empty(),
			"Registro das últimas %s runs: resultado, time final, MVP e caminho escolhido." % Progress.MAX_HISTORY
			if not Progress.get_history().is_empty()
			else "Termine uma run (vitória ou derrota) para começar o registro."],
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
	elif id == "compositions":
		_open_file("composicoes.md")
	elif id == "achievements":
		_open_file("historico.log")
	elif id == "runs":
		_open_file("runs.log")
	elif id == "items":
		_open_file("itens.md")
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
		"[color=#6a9955]>[/color] %s/%s personagens e %s/%s composições descobertos" % [
			Progress.known_unit_count(), UNIT_POOL.available_units.size(), Progress.known_trait_count(), _all_traits().size()],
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
			a.append({"i": 0, "t": _kw("const") + " " + _vr("UNIDADES") + " = " + _nm(str(UNIT_POOL.available_units.size()))})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": _kw("func") + " " + _fn("menu") + "():"})
			a.append({"i": 1, "a": "jogar()", "c": "# inicia a partida", "id": "play"})
			a.append({"i": 1, "a": "personagens()", "c": "# abre personagens.json", "id": "chars"})
			a.append({"i": 1, "a": "composicoes()", "c": "# abre composicoes.md", "id": "comps"})
			a.append({"i": 1, "a": "itens()", "c": "# abre itens.md", "id": "items"})
			if Progress.get_stat("runs") > 0:
				a.append({"i": 1, "a": "historico()", "c": "# abre historico.log", "id": "history"})
			if not Progress.get_history().is_empty():
				a.append({"i": 1, "a": "runs()", "c": "# abre runs.log", "id": "runs"})
			a.append({"i": 1, "a": "sobre()", "c": "# abre sobre.md", "id": "about"})
			a.append({"i": 1, "a": "sair()", "c": "# fecha o jogo", "id": "quit"})
		"personagens.json":
			a.append_array(_characters_file())
		"composicoes.md":
			a.append_array(_compositions_file())
		"historico.log":
			a.append_array(_history_file())
		"runs.log":
			a.append_array(_runs_file())
		"itens.md":
			a.append_array(_items_file())
		"sobre.md":
			a.append({"i": 0, "t": _kw("# ASSEMBLE")})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": "Auto battler com tema de computacao e robotica."})
			a.append({"i": 0, "t": " "})
			a.append({"i": 0, "t": _kw("## Como jogar")})
			a.append({"i": 0, "t": _st("-") + " Compre unidades na loja"})
			a.append({"i": 0, "t": _st("-") + " Posicione no tabuleiro"})
			a.append({"i": 0, "t": _st("-") + " Clique em iniciar batalha"})
			a.append({"i": 0, "t": _st("-") + " Atravesse o mapa e derrote o " + _ty("Ransomware")})
			a.append({"i": 0, "t": _st("-") + " Consulte " + _fn("personagens.json") + " e " + _fn("composicoes.md")})
			a.append({"i": 0, "t": _st("-") + " Venda unidades em " + _fn("Vender")})
	return a


func _language_of(file_name: String) -> String:
	if file_name.ends_with(".gd"):
		return "GDScript"
	if file_name.ends_with(".json"):
		return "JSON"
	if file_name.ends_with(".log"):
		return "Log"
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
		"comps":
			_open_file("composicoes.md")
		"history":
			_open_file("historico.log")
		"runs":
			_open_file("runs.log")
		"items":
			_open_file("itens.md")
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


# ---------------------------------------------------------------- compêndio (progresso salvo)

const WRAP_CHARS := 50


## Todas as composições, famílias primeiro.
func _all_traits() -> Array[Trait]:
	var found: Array[Trait] = []
	for unit_stats: UnitStats in UNIT_POOL.available_units:
		for t: Trait in unit_stats.traits:
			if not found.has(t):
				found.append(t)
	# Desbloqueadas primeiro; depois famílias antes de funções; depois por nome.
	found.sort_custom(func(a: Trait, b: Trait):
		var a_known := Progress.trait_level(a.name) > 0
		var b_known := Progress.trait_level(b.name) > 0
		if a_known != b_known:
			return a_known
		if a.is_role != b.is_role:
			return not a.is_role
		return a.name < b.name)
	return found


## Quebra um texto em linhas de até WRAP_CHARS caracteres.
func _wrap(text: String, width := WRAP_CHARS) -> PackedStringArray:
	var lines: PackedStringArray = []
	for paragraph in text.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			if line.length() + word.length() + 1 > width and not line.is_empty():
				lines.append(line)
				line = word
			else:
				line = word if line.is_empty() else line + " " + word
		lines.append(line)
	return lines


func _add_comment_block(a: Array, indent: int, text: String) -> void:
	for line in _wrap(text, WRAP_CHARS - indent * 2):
		a.append({"i": indent, "t": _cm("// " + line)})


func _characters_file() -> Array:
	var a: Array = []
	var units: Array = UNIT_POOL.available_units.duplicate()
	units.sort_custom(func(x: UnitStats, y: UnitStats):
		return x.gold_cost < y.gold_cost if x.gold_cost != y.gold_cost else x.name < y.name)
	a.append({"i": 0, "t": _cm("// personagens.json - %s/%s descobertos" % [Progress.known_unit_count(), units.size()])})
	a.append({"i": 0, "t": _cm("// compre um personagem numa run para liberar os dados")})
	a.append({"i": 0, "t": " "})
	a.append({"i": 0, "t": "{"})
	for u: UnitStats in units:
		if not Progress.is_unit_known(u.name):
			a.append({"i": 1, "t": _vr("\"???\"") + ": { " + _cm("// custo %s - bloqueado" % u.gold_cost) + " },"})
			continue
		a.append({"i": 1, "t": _vr("\"%s\"" % u.name) + ": {"})
		a.append({"i": 2, "t": _vr("\"custo\"") + ": " + _nm(str(u.gold_cost)) + ","})
		var traits: PackedStringArray = []
		for t: Trait in u.traits:
			traits.append(_st("\"%s\"" % t.name))
		a.append({"i": 2, "t": _vr("\"composicoes\"") + ": [lb]" + ", ".join(traits) + "[rb],"})
		a.append({"i": 2, "t": _vr("\"vida\"") + ": " + _nm(str(u.get_max_health())) + ", " +
			_vr("\"dano\"") + ": " + _nm(str(u.get_attack_damage())) + ", " +
			_vr("\"alcance\"") + ": " + _nm(str(u.attack_range)) + ","})
		a.append({"i": 2, "t": _vr("\"vel_ataque\"") + ": " + _nm(str(u.attack_speed)) + ", " +
			_vr("\"armadura\"") + ": " + _nm(str(u.armor)) + ", " +
			_vr("\"mana\"") + ": " + _nm(str(u.max_mana)) + ","})
		var tags: PackedStringArray = []
		if u.overheat:
			tags.append(_st("\"Superaquecimento\""))
		if u.loose_connection:
			tags.append(_st("\"Solda Fria\""))
		if u.immobile:
			tags.append(_st("\"Imóvel\""))
		if u.displacement_immune:
			tags.append(_st("\"Inabalável\""))
		if not tags.is_empty():
			a.append({"i": 2, "t": _vr("\"especial\"") + ": [lb]" + ", ".join(tags) + "[rb],"})
		if u.ability_name:
			a.append({"i": 2, "t": _vr("\"habilidade\"") + ": " + _st("\"%s\"" % u.ability_name) + ","})
			_add_comment_block(a, 3, u.get_ability_description())
		if u.passive_name:
			a.append({"i": 2, "t": _vr("\"passiva\"") + ": " + _st("\"%s\"" % u.passive_name) + ","})
			_add_comment_block(a, 3, u.get_passive_description())
		var best := Progress.best_tier(u.name)
		a.append({"i": 2, "t": _vr("\"melhor\"") + ": " + _st("\"%s estrela%s\"" % [best, "s" if best > 1 else ""])})
		a.append({"i": 1, "t": "},"})
	a.append({"i": 0, "t": "}"})
	return a


func _compositions_file() -> Array:
	var a: Array = []
	var traits := _all_traits()
	a.append({"i": 0, "t": _kw("# Composições - %s/%s desbloqueadas" % [Progress.known_trait_count(), traits.size()])})
	a.append({"i": 0, "t": _cm("Ative uma composição numa batalha para liberar os bônus.")})
	a.append({"i": 0, "t": _cm("Use a roda do mouse para rolar.")})
	for t: Trait in traits:
		a.append({"i": 0, "t": " "})
		var kind := "função" if t.is_role else "família"
		var levels: PackedStringArray = []
		for req: int in t.unit_requirements:
			levels.append(str(req))
		var members: Array = UNIT_POOL.available_units.filter(func(u: UnitStats): return u.traits.has(t))
		var best := Progress.trait_level(t.name)
		if best <= 0:
			a.append({"i": 0, "t": _kw("## ???") + _cm("  -  %s  -  níveis %s" % [kind, "/".join(levels)])})
			a.append({"i": 0, "t": _cm("// bloqueada: ative-a numa batalha")})
			var known := members.filter(func(u: UnitStats): return Progress.is_unit_known(u.name)).size()
			a.append({"i": 0, "t": _cm("// %s personagens, descobertos: %s" % [members.size(), known])})
			continue
		a.append({"i": 0, "t": _kw("## %s" % t.name) + _cm("  -  %s  -  níveis %s" % [kind, "/".join(levels)])})
		for line in _wrap(t.description):
			a.append({"i": 0, "t": line})
		a.append({"i": 0, "t": " "})
		for i in t.level_descriptions.size():
			var reached := i < best
			var mark := "[x]" if reached else "[ ]"
			var wrapped := _wrap(t.level_descriptions[i], WRAP_CHARS - 4)
			for j in wrapped.size():
				var prefix := (mark + " ") if j == 0 else "    "
				var text: String = prefix + wrapped[j]
				a.append({"i": 1, "t": _c("#7dff8a", text) if reached else _c("#858585", text)})
		var names: PackedStringArray = []
		for u: UnitStats in members:
			names.append(u.name if Progress.is_unit_known(u.name) else "???")
		a.append({"i": 0, "t": " "})
		for line in _wrap("Membros: " + ", ".join(names)):
			a.append({"i": 0, "t": _ty(line)})
	return a


func _history_file() -> Array:
	var a: Array = []
	var floors := Balance.cfg.run_floors
	var three_stars := UNIT_POOL.available_units.filter(func(u: UnitStats): return Progress.best_tier(u.name) >= 3).size()
	var rows := [
		["run", "runs iniciadas", str(Progress.get_stat("runs"))],
		["run", "vitórias", str(Progress.get_stat("victories"))],
		["run", "melhor andar", "%s/%s" % [Progress.get_stat("best_floor"), floors]],
		["run", "chefes derrotados", str(Progress.get_stat("bosses"))],
		["colecao", "personagens", "%s/%s" % [Progress.known_unit_count(), UNIT_POOL.available_units.size()]],
		["colecao", "composições", "%s/%s" % [Progress.known_trait_count(), _all_traits().size()]],
		["colecao", "personagens 3 estrelas", str(three_stars)],
	]
	a.append({"i": 0, "t": _cm("# historico.log - progresso salvo entre runs")})
	a.append({"i": 0, "t": " "})
	for row in rows:
		var label: String = row[1]
		var dots := ".".repeat(maxi(2, 26 - label.length()))
		a.append({"i": 0, "t": _c("#569cd6", "[%s]" % row[0]) + " " + label + " " + _cm(dots) + " " + _nm(row[2])})
	if not Progress.get_history().is_empty():
		a.append({"i": 0, "t": " "})
		a.append({"i": 0, "t": _cm("// detalhes de cada run em runs.log")})
	return a


func _runs_file() -> Array:
	var a: Array = []
	var history := Progress.get_history()
	a.append({"i": 0, "t": _cm("// runs.log - %s runs registradas (guarda as %s mais recentes)" % [history.size(), Progress.MAX_HISTORY])})
	a.append({"i": 0, "t": _cm("// use a roda do mouse para rolar")})
	for run: Dictionary in history:
		a.append({"i": 0, "t": " "})
		var victory: bool = run.get("victory", false)
		var result := _c("#7dff8a", "VITORIA") if victory else _c("#ff6b6b", "DERROTA")
		a.append({"i": 0, "t": _kw("== Run #%s" % run.get("number", "?")) + "  " + _cm(str(run.get("date", ""))) + "  " + result +
			"  " + _nm("andar %s/%s" % [run.get("floor", 0), run.get("floors", 10)])})
		if not victory and str(run.get("defeated_by", "")) != "":
			a.append({"i": 1, "t": _c("#ff6b6b", "derrotado por: %s" % run.defeated_by)})
		elif victory:
			a.append({"i": 1, "t": _c("#7dff8a", "o Ransomware foi descriptografado!")})
		a.append({"i": 1, "t": "vida %s/%s   nível %s   ouro final %s   ouro ganho %s" % [
			run.get("hp", 0), run.get("max_hp", 0), run.get("level", 0), run.get("gold", 0), run.get("gold_earned", 0)]})
		a.append({"i": 1, "t": "batalhas: %s vitórias, %s derrotas" % [run.get("wins", 0), run.get("losses", 0)]})
		a.append({"i": 1, "t": "elites vencidas: %s   melhor sequência: %s" % [run.get("elites", 0), run.get("best_streak", 0)]})
		a.append({"i": 1, "t": _cm("duração: %s min" % run.get("minutes", 0))})
		var mvp := str(run.get("mvp", ""))
		if mvp != "":
			var total := maxi(int(run.get("total_damage", 0)), 1)
			var share := roundi(100.0 * int(run.get("mvp_damage", 0)) / total)
			a.append({"i": 1, "t": _fn("MVP: %s" % mvp) + "  " + _nm("%s de dano (%s%% do time)" % [run.get("mvp_damage", 0), share])})
		var team: PackedStringArray = []
		for unit: Dictionary in run.get("team", []):
			team.append("%s %s" % [unit.get("name", "?"), "*".repeat(int(unit.get("tier", 1)))])
		if not team.is_empty():
			var lines := _wrap("time: " + ", ".join(team), WRAP_CHARS - 2)
			for i in lines.size():
				a.append({"i": 1 if i == 0 else 2, "t": _ty(lines[i])})
		var traits: Array = run.get("traits", [])
		if not traits.is_empty():
			for line in _wrap("composições: " + ", ".join(traits), WRAP_CHARS - 2):
				a.append({"i": 1, "t": _st(line)})
		var visited: Dictionary = run.get("nodes", {})
		if not visited.is_empty():
			var path: PackedStringArray = []
			for node_type in visited:
				path.append("%s x%s" % [node_type, visited[node_type]])
			for line in _wrap("caminho: " + ", ".join(path), WRAP_CHARS - 2):
				a.append({"i": 1, "t": _cm(line)})
	return a


func _items_file() -> Array:
	var a: Array = []
	var total := ITEM_DB.components.size() + ITEM_DB.combined.size()
	a.append({"i": 0, "t": _kw("# Itens - já obtidos: %s/%s" % [Progress.known_item_count(), total])})
	a.append({"i": 0, "t": _cm("Componentes caem em batalhas, elites, eventos e lojas.")})
	a.append({"i": 0, "t": _cm("Solte 2 componentes na mesma unidade para montar um item.")})
	a.append({"i": 0, "t": _cm("[x] = já obtido em alguma run. Role com a roda do mouse.")})

	a.append({"i": 0, "t": " "})
	a.append({"i": 0, "t": _kw("## Componentes")})
	for item: Item in ITEM_DB.components:
		a.append({"i": 0, "t": " "})
		a.append({"i": 0, "t": _item_title(item)})
		for line in _wrap(item.description, WRAP_CHARS - 4):
			a.append({"i": 2, "t": line})
		var combos: PackedStringArray = []
		for recipe in ITEM_DB.get_recipes_using(item):
			combos.append("+ %s = %s" % [recipe.get_other_source_item(item).name, recipe.result.name])
		for combo in combos:
			a.append({"i": 2, "t": _ty(combo)})

	a.append({"i": 0, "t": " "})
	a.append({"i": 0, "t": _kw("## Itens combinados")})
	for item: Item in ITEM_DB.combined:
		a.append({"i": 0, "t": " "})
		var recipe := ITEM_DB.get_recipe_producing(item)
		var source := ""
		if recipe:
			source = "  =  %s + %s" % [recipe.source_item_1.name, recipe.source_item_2.name]
		a.append({"i": 0, "t": _item_title(item) + _ty(source)})
		for line in _wrap(item.description, WRAP_CHARS - 4):
			a.append({"i": 2, "t": line})
	return a


func _item_title(item: Item) -> String:
	var known := Progress.is_item_known(item)
	var mark := _c("#7dff8a", "[x]") if known else _c("#858585", "[ ]")
	return mark + " " + _fn(item.name)
