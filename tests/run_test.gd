extends Node
## Teste automatizado de uma run completa (headless): escolhe nós do mapa,
## coloca unidades no tabuleiro, luta, responde eventos/loja/descanso e
## segue até o chefe ou até a vida acabar.
## Uso: Godot --headless --path . res://tests/run_test.tscn

const ARENA := preload("res://scenes/arena/arena.tscn")
const UNIT_SCENE := preload("res://scenes/unit/unit.tscn")
const POOL := preload("res://data/unit_pool/unit_pool.tres")
const MAX_STEPS := 400

var arena: Arena
var run: RunController
var log_lines: PackedStringArray = []


func _ready() -> void:
	Progress.enabled = false
	Engine.time_scale = 8.0
	Arena.run_enabled = true
	arena = ARENA.instantiate()
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	run = arena.get_node("RunController")
	_check_map()
	await _play()
	print("RUN TEST LOG: ", " > ".join(log_lines))
	print("RUN TEST FIM")
	Arena.run_enabled = true
	get_tree().quit()


func _check_map() -> void:
	var counts := {}
	for node in run.nodes:
		var t: String = node.get_type_name()
		counts[t] = counts.get(t, 0) + 1
	# todo nó (exceto o chefe) precisa ter saída, e o chefe precisa ser alcançável
	var dead_ends := run.nodes.filter(func(n: RunNode): return n.type != RunNode.Type.BOSS and n.next.is_empty())
	print("RUN TEST MAPA: %s nós %s | becos sem saída: %s" % [run.nodes.size(), counts, dead_ends.size()])


func _play() -> void:
	for step in MAX_STEPS:
		await get_tree().process_frame
		if run.dialog.visible:
			var title: String = run.dialog._title.text
			if title in ["Fim da run", "Ato 1 concluido!"]:
				log_lines.append("FIM: " + title)
				return
			_press_first_option(title)
			continue
		if run.map_ui.visible and run.map_ui.choosing:
			var ids: Array[int] = run.map_ui.available
			var id: int = ids[randi() % ids.size()]
			log_lines.append("%s(a%s)" % [run.nodes[id].get_type_name(), run.nodes[id].floor_index + 1])
			run.map_ui._on_node_pressed(id)
			continue
		var gs: GameState = arena.battle_handler.game_state
		if gs.encounter_ready and not gs.is_battling():
			_fill_board()
			gs.current_phase = GameState.Phase.BATTLE
			var elapsed := 0.0
			while gs.is_battling() and elapsed < 200.0:
				await get_tree().process_frame
				elapsed += get_process_delta_time()
			if gs.is_battling():
				log_lines.append("BATALHA TRAVOU")
				return
	log_lines.append("LIMITE DE PASSOS")


func _press_first_option(title: String) -> void:
	var all: Array = run.dialog._options.get_children() + run.dialog._footer.get_children()
	var buttons := all.filter(
		func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
	if buttons.is_empty():
		return
	var button: Button = buttons[0]
	if title.begins_with("Loja"):
		button = buttons[buttons.size() - 1]  # sai da loja (rodapé)
	if title in ["Vitoria!", "Derrota"]:
		log_lines.append(title + "(vida %s)" % run.hp)
	button.pressed.emit()


## Completa o tabuleiro até o limite do nível com unidades do pool.
func _fill_board() -> void:
	var grid := arena.game_area.unit_grid
	var level: int = arena.shop.player_stats.level
	var units := POOL.available_units.duplicate()
	units.shuffle()
	var i := 0
	while grid.get_all_units().size() < level and not grid.is_grid_full():
		var unit := UNIT_SCENE.instantiate() as Unit
		grid.add_child(unit)
		var tile := grid.get_first_empty_tile()
		grid.add_unit(tile, unit)
		unit.global_position = arena.game_area.get_global_from_tile(tile) - Arena.HALF_CELL_SIZE
		unit.stats = units[i % units.size()]
		unit.stats.tier = 2 if run.current and run.current.floor_index >= 5 else 1
		i += 1
