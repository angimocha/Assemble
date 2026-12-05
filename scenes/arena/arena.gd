class_name Arena
extends Node2D

const CELL_SIZE := Vector2(32, 32)
const HALF_CELL_SIZE := Vector2(16, 16)
const QUARTER_CELL_SIZE := Vector2(8, 8)

## false = não inicia a run (usado pelo teste de fumaça).
static var run_enabled := true

@export var arena_music_stream: AudioStream

@onready var game_area: PlayArea = $GameArea
@onready var battle_grid: UnitGrid = $GameArea/BattleUnitGrid
@onready var bench_items: BenchItems = $BenchItems
@onready var sell_portal: SellPortal = $SellPortal
@onready var unit_mover: UnitMover = $UnitMover
@onready var unit_spawner: UnitSpawner = $UnitSpawner
@onready var unit_combiner: UnitCombiner = $UnitCombiner
@onready var trait_tracker: TraitTracker = $TraitTracker
@onready var battle_handler: BattleHandler = $BattleHandler
@onready var shop: Shop = %Shop
@onready var traits: Traits = %Traits


func _ready() -> void:
	unit_spawner.unit_spawned.connect(unit_mover.setup_unit)
	unit_spawner.unit_spawned.connect(sell_portal.setup_unit)
	unit_spawner.unit_spawned.connect(unit_combiner.queue_unit_combination_update.unbind(1))
	shop.unit_bought.connect(unit_spawner.spawn_unit)
	trait_tracker.traits_changed.connect(traits.update_traits)
	sell_portal.unit_sold.connect(bench_items.return_items_from_unit)
	unit_combiner.items_overflow.connect(bench_items.add_items)
	unit_spawner.unit_spawned.connect(func(unit: Unit): Progress.discover_unit(unit.stats))
	
	MusicPlayer.play_music(arena_music_stream)
	UnitNavigation.initialize(battle_grid, game_area)
	
	if run_enabled:
		var run := RunController.new()
		run.name = "RunController"
		add_child(run)
	else:
		# Sem run (teste/arena avulsa): batalhas livres contra o encontro padrão.
		battle_handler.game_state.encounter_ready = true
