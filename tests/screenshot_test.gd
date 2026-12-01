extends Node
## Captura telas da run para revisão visual (precisa de janela, não headless).
## Uso: Godot --path . res://tests/screenshot_test.tscn -- --out=C:/pasta

const ARENA := preload("res://scenes/arena/arena.tscn")
const UNIT_SCENE := preload("res://scenes/unit/unit.tscn")
const ITEM_DB := preload("res://data/items/item_db.tres")

var out_dir := "user://screens"
var arena: Arena
var run: RunController


func _ready() -> void:
	Progress.enabled = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Arena.run_enabled = true
	arena = ARENA.instantiate()
	add_child(arena)
	run = arena.get_node("RunController")
	await _wait(0.6)
	await _shot("01_boas_vindas")
	_press_first()
	await _wait(0.4)
	await _shot("02_mapa")
	# escolhe a primeira batalha
	run.map_ui._on_node_pressed(run.map_ui.available[0])
	await _wait(0.3)
	_place_team(["python", "drone", "gnu", "perl", "seguidor_linha"])
	arena.shop.player_stats.level = 5
	await _wait(0.6)
	await _shot("03_preparacao")
	arena.unit_mover._set_highlighters(true)
	await _wait(0.2)
	await _shot("03b_arrastando")
	arena.unit_mover._set_highlighters(false)
	# detalhe da composição O'Reilly
	var traits_ui: Traits = arena.traits
	for trait_ui in traits_ui.trait_container.get_children():
		if (trait_ui as TraitUI).trait_data.name == "O'Reilly":
			TooltipHandler.popup.show_popup(TraitDetail.create(trait_ui.trait_data, trait_ui.unique_units, get_tree()), Vector2i(80, 40))
	await _wait(0.4)
	await _shot("04_detalhe_composicao")
	TooltipHandler.popup.hide_popup()
	# tooltip de unidade com item
	var unit: Unit = arena.game_area.unit_grid.get_all_units()[0]
	unit.item_handler.add_item(ITEM_DB.combined[1].duplicate())
	unit.get_node("UnitTooltipHandler")._on_input_event(null, _right_click(), 0)
	await _wait(0.4)
	await _shot("05_tooltip_unidade")
	TooltipHandler.popup.hide_popup()
	# batalha
	arena.battle_handler.game_state.current_phase = GameState.Phase.BATTLE
	await _wait(2.5)
	await _shot("06_batalha")
	get_tree().quit()


func _right_click() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "tooltip"
	event.pressed = true
	return event


func _press_first() -> void:
	var buttons := run.dialog._footer.get_children() + run.dialog._options.get_children()
	if not buttons.is_empty():
		(buttons[0] as Button).pressed.emit()


func _place_team(names: Array) -> void:
	var grid := arena.game_area.unit_grid
	for i in names.size():
		var unit := UNIT_SCENE.instantiate() as Unit
		grid.add_child(unit)
		var tile := Vector2i(2 + i % 2, 1 + i)
		grid.add_unit(tile, unit)
		unit.global_position = arena.game_area.get_global_from_tile(tile) - Arena.HALF_CELL_SIZE
		unit.stats = load("res://data/units/%s.tres" % names[i])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [out_dir, file_name])
	print("SHOT ", file_name)
