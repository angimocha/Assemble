class_name TraitDetail
extends VBoxContainer
## Detalhe de uma composição (aberto ao clicar no painel de traits):
## bônus de cada nível (o ativo em destaque) e os personagens que fazem
## parte dela — no tabuleiro (borda verde), no banco (borda azul) ou que
## você ainda não tem (apagados).

const UNIT_POOL := preload("res://data/unit_pool/unit_pool.tres")
const ACTIVE_COLOR := "fafa82"
const BOARD_COLOR := Color("7dff8a")
const BENCH_COLOR := Color("6fb7ff")
const WIDTH := 220.0


static func create(trait_data: Trait, unique_units: int, tree: SceneTree) -> TraitDetail:
	var detail := TraitDetail.new()
	detail.add_theme_constant_override("separation", 4)
	detail._build(trait_data, unique_units, tree)
	return detail


func _build(trait_data: Trait, unique_units: int, tree: SceneTree) -> void:
	# Título
	var header := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = trait_data.icon
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(icon)
	var title := Label.new()
	title.text = "%s  (%s)" % [trait_data.name, "função" if trait_data.is_role else "família"]
	header.add_child(title)
	add_child(header)

	# Descrição + níveis
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size = Vector2(WIDTH, 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("line_separation", -2)
	var level := trait_data.unit_requirements.filter(func(req: int): return unique_units >= req).size()
	var lines: PackedStringArray = [trait_data.description, ""]
	for i in trait_data.level_descriptions.size():
		var line := trait_data.level_descriptions[i]
		if i == level - 1:
			lines.append("[color=#%s]> %s[/color]" % [ACTIVE_COLOR, line])
		else:
			lines.append("[color=#8a8a8a]%s[/color]" % line)
	lines.append("")
	lines.append("No tabuleiro: [color=#%s]%s[/color] únicos" % [ACTIVE_COLOR, unique_units])
	text.text = "\n".join(lines)
	add_child(text)

	# Membros
	var owned := _owned_units(tree)
	var members := HFlowContainer.new()
	members.custom_minimum_size = Vector2(WIDTH, 0)
	members.add_theme_constant_override("h_separation", 2)
	members.add_theme_constant_override("v_separation", 2)
	for stats: UnitStats in UNIT_POOL.available_units:
		if stats.traits.has(trait_data):
			members.add_child(_member_portrait(stats, owned.get(stats.name, "")))
	add_child(members)

	var legend := RichTextLabel.new()
	legend.bbcode_enabled = true
	legend.fit_content = true
	legend.scroll_active = false
	legend.custom_minimum_size = Vector2(WIDTH, 0)
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.text = "[color=#7dff8a]tabuleiro[/color] · [color=#6fb7ff]banco[/color] · [color=#666666]não tem[/color]"
	add_child(legend)


func _member_portrait(stats: UnitStats, where: String) -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12)
	style.set_border_width_all(1)
	style.border_color = BOARD_COLOR if where == "board" else (BENCH_COLOR if where == "bench" else Color(0.25, 0.25, 0.25))
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -4)
	var portrait := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = stats.get_spritesheet()
	atlas.region = Rect2(Vector2(stats.skin_coordinates) * Arena.CELL_SIZE, Arena.CELL_SIZE)
	portrait.texture = atlas
	portrait.custom_minimum_size = Vector2(32, 32)
	box.add_child(portrait)
	var name_label := Label.new()
	name_label.text = "%s $%s" % [stats.name.substr(0, 9), stats.gold_cost]
	name_label.add_theme_font_size_override("font_size", 8)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	panel.add_child(box)
	panel.tooltip_text = stats.name
	if where == "":
		panel.modulate = Color(1, 1, 1, 0.35)
	return panel


## nome -> "board" | "bench" para as unidades que o jogador possui.
func _owned_units(tree: SceneTree) -> Dictionary:
	var owned := {}
	for node: Node in tree.get_nodes_in_group("units"):
		var unit := node as Unit
		if not unit or not unit.stats:
			continue
		var on_board := unit.get_parent() and unit.get_parent().name == "ArenaUnitGrid"
		if on_board:
			owned[unit.stats.name] = "board"
		elif not owned.has(unit.stats.name):
			owned[unit.stats.name] = "bench"
	return owned
