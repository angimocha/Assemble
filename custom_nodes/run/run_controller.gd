class_name RunController
extends Node
## Conduz a run do Ato 1 dentro da Arena (o time do jogador nunca sai de cena):
## mapa de nós → encontro (batalha/elite/chefe, evento, loja, descanso) →
## economia e recompensas → mapa ... até o chefe.
## Todos os números vêm de BalanceConfig.

const ITEM_DB := preload("res://data/items/item_db.tres")
const UNIT_POOL := preload("res://data/unit_pool/unit_pool.tres")
const EVENT_LIST := preload("res://data/run/event_list.tres")
const MENU_SCENE := "res://scenes/menu/menu_ide.tscn"
## Trilhas da run: preparação/mapa, batalha comum/elite e chefe.
const MUSIC_PREPARATION := preload("res://sounds/kulakovka-cyberpunk-music-624631.mp3")
const MUSIC_BATTLE := preload("res://sounds/monume-cyberpunk-603951.mp3")
const MUSIC_BOSS := preload("res://sounds/poradovskyi-cyberpunk-cyberpunk-music-632727.mp3")

var arena: Arena
var player_stats: PlayerStats = preload("res://data/player/player_stats.tres")
var game_state: GameState = preload("res://data/game_state/game_state.tres")
var rng := RandomNumberGenerator.new()
var nodes: Array[RunNode] = []
var current: RunNode
var hp := 0
var max_hp := 0
var win_streak := 0
var loss_streak := 0
var _used_events: Array[RunEvent] = []
var _shop_offers: Array[Dictionary] = []

## Estatísticas da run atual (vão para o histórico de runs no menu).
## Dano causado por personagem do jogador nesta run (nome -> dano).
static var damage_log: Dictionary = {}
var battles_won := 0
var battles_lost := 0
var elites_won := 0
var nodes_visited := {}
var gold_earned := 0
var best_streak := 0
var _start_msec := 0
var _last_defeat := ""
var hud: RunHUD
var map_ui: RunMapUI
var dialog: ChoiceDialog


func _ready() -> void:
	arena = get_parent() as Arena
	_build_ui()
	arena.battle_handler.battle_finished.connect(_on_battle_finished)
	player_stats.changed.connect(_update_hud)
	game_state.changed.connect(_update_music)
	start_run()


## Troca a trilha conforme o momento: preparação, batalha ou chefe.
func _update_music() -> void:
	if not game_state.is_battling():
		MusicPlayer.play_music(MUSIC_PREPARATION)
	elif current and current.type == RunNode.Type.BOSS:
		MusicPlayer.play_music(MUSIC_BOSS)
	else:
		MusicPlayer.play_music(MUSIC_BATTLE)


func _build_ui() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 1
	add_child(hud_layer)
	hud = RunHUD.new()
	hud_layer.add_child(hud)
	hud.map_requested.connect(_on_map_requested)

	var overlay := CanvasLayer.new()
	overlay.layer = 3
	add_child(overlay)
	map_ui = RunMapUI.new()
	overlay.add_child(map_ui)
	map_ui.node_chosen.connect(_on_node_chosen)
	dialog = ChoiceDialog.new()
	overlay.add_child(dialog)


# ------------------------------------------------------------ início

func start_run() -> void:
	var cfg := Balance.cfg
	rng.randomize()
	game_state.current_phase = GameState.Phase.PREPARATION
	game_state.encounter_ready = false
	player_stats.level = cfg.run_start_level
	player_stats.xp = 0
	player_stats.gold = cfg.run_start_gold
	max_hp = cfg.run_start_hp
	hp = max_hp
	win_streak = 0
	loss_streak = 0
	damage_log = {}
	battles_won = 0
	battles_lost = 0
	elites_won = 0
	nodes_visited = {}
	gold_earned = 0
	best_streak = 0
	_start_msec = Time.get_ticks_msec()
	_last_defeat = ""
	nodes = MapGenerator.generate(cfg, rng)
	Progress.record_run_start()
	current = null
	_update_hud()
	dialog.open(
		"Ato 1 - Assemble",
		"Monte seu time e atravesse o mapa ate o [color=#ff6b6b]Ransomware[/color].\n" +
		"- Escolha o caminho: batalhas, elites, eventos, lojas e descanso.\n" +
		"- Depois de cada combate voce ganha [color=#ffd700]%s de ouro + juros[/color] (1 a cada %s guardados, ate %s) e bonus de sequencia.\n" % [cfg.income_base, cfg.interest_step, cfg.interest_cap] +
		"- Derrotas tiram vida da run. Vida %s." % max_hp,
		[{"text": "Abrir o mapa", "primary": true, "callback": _show_map.bind(true)}]
	)


# ------------------------------------------------------------ mapa

func _available_ids() -> Array[int]:
	var ids: Array[int] = []
	if current == null:
		for node in nodes:
			if node.floor_index == 0:
				ids.append(node.id)
	else:
		ids.assign(current.next)
	return ids


func _show_map(choose: bool) -> void:
	map_ui.show_map(nodes, _available_ids(), current.id if current else -1, choose, "Vida %s/%s" % [hp, max_hp])


func _on_map_requested() -> void:
	if dialog.visible or map_ui.visible:
		return
	_show_map(false)


func _on_node_chosen(id: int) -> void:
	current = nodes[id]
	var type_name := current.get_type_name()
	nodes_visited[type_name] = int(nodes_visited.get(type_name, 0)) + 1
	_update_hud()
	match current.type:
		RunNode.Type.BATTLE, RunNode.Type.ELITE, RunNode.Type.BOSS:
			_start_encounter()
		RunNode.Type.EVENT:
			_show_event()
		RunNode.Type.SHOP:
			_open_shop()
		RunNode.Type.REST:
			_show_rest()


func _complete_node() -> void:
	current.visited = true
	_update_hud()
	_show_map(true)


# ------------------------------------------------------------ combate

func _start_encounter() -> void:
	var specs := EnemyGenerator.generate(current.floor_index, current.type, UNIT_POOL.available_units, ITEM_DB, rng)
	arena.battle_handler.time_limit = Balance.cfg.boss_battle_time_limit if current.type == RunNode.Type.BOSS \
		else Balance.cfg.battle_time_limit
	arena.battle_handler.setup_encounter(specs)
	game_state.encounter_ready = true
	TooltipHandler.show_timed_popup(
		"%s! Inimigos a direita (botao direito = detalhes). Monte o time e inicie a batalha." % current.get_type_name(), 3.0)


func _on_battle_finished(victory: bool, enemy_tiers_left: int, timed_out: bool) -> void:
	if not current or not current.is_combat():
		return
	var cfg := Balance.cfg
	game_state.encounter_ready = false
	var lines: PackedStringArray = []
	var is_boss := current.type == RunNode.Type.BOSS

	if victory:
		win_streak += 1
		loss_streak = 0
		battles_won += 1
		best_streak = maxi(best_streak, win_streak)
		if current.type == RunNode.Type.ELITE:
			elites_won += 1
	else:
		loss_streak += 1
		win_streak = 0
		battles_lost += 1
		_last_defeat = "%s no andar %s" % [current.get_type_name(), current.floor_index + 1]
		var damage := cfg.boss_loss_damage if is_boss else cfg.loss_base_damage + floori(current.floor_index * cfg.loss_damage_per_floor)
		damage += enemy_tiers_left * cfg.loss_damage_per_enemy_tier
		if not is_boss:
			damage = mini(damage, cfg.loss_damage_cap)
		hp -= damage
		lines.append("[color=#ff6b6b]-%s de vida[/color]%s (vida %s/%s)" % [damage, " - tempo esgotado" if timed_out else "", maxi(hp, 0), max_hp])

	# Economia: juros sobre o que estava guardado + renda + sequência.
	var interest := mini(player_stats.gold / maxi(cfg.interest_step, 1), cfg.interest_cap)
	var streak := maxi(win_streak, loss_streak)
	var streak_bonus: int = Balance.pick(cfg.streak_bonus, streak, 0)
	var floor_bonus := floori(current.floor_index * cfg.income_per_floor)
	var income := cfg.income_base + floor_bonus + interest + streak_bonus + (cfg.win_bonus if victory else 0)
	lines.append("Renda: [color=#ffd700]+%s de ouro[/color] (base %s, andar %s, juros %s, sequencia %s%s)" % [
		income, cfg.income_base, floor_bonus, interest, streak_bonus, ", vitoria %s" % cfg.win_bonus if victory else ""])

	if victory and current.type == RunNode.Type.BATTLE and rng.randf() < cfg.battle_item_drop_chance:
		var drop: Item = ITEM_DB.components[rng.randi_range(0, ITEM_DB.components.size() - 1)]
		arena.bench_items.add_new_item(drop)
		lines.append("Componente encontrado: [color=#9fd3ff]%s[/color]" % drop.name)
	if victory and current.type == RunNode.Type.ELITE:
		income += cfg.elite_bonus_gold
		lines.append("Elite derrotada: [color=#ffd700]+%s de ouro[/color] e escolha de componente" % cfg.elite_bonus_gold)

	player_stats.gold += income
	gold_earned += income
	if not player_stats.is_max_level():
		player_stats.xp += cfg.xp_per_combat
		lines.append("+%s de XP" % cfg.xp_per_combat)
	if cfg.free_reroll_after_combat:
		arena.shop.refresh()
	_update_hud()

	var title := "Vitoria!" if victory else "Derrota"
	dialog.open(title, "\n".join(lines), [{"text": "Continuar", "primary": true, "callback": _after_combat.bind(victory)}])


func _after_combat(victory: bool) -> void:
	if hp <= 0:
		_game_over()
		return
	match current.type:
		RunNode.Type.BOSS:
			if victory:
				_run_victory()
			else:
				TooltipHandler.show_timed_popup("O Ransomware ainda resiste. Reforce o time e tente de novo!", 2.5)
				_start_encounter()
		RunNode.Type.ELITE:
			if victory:
				_offer_item_choice(Balance.cfg.elite_item_choices, _complete_node)
			else:
				_complete_node()
		_:
			_complete_node()


func _offer_item_choice(count: int, then: Callable) -> void:
	var options := []
	var pool := ITEM_DB.components.duplicate()
	pool.shuffle()
	for i in mini(count, pool.size()):
		var item: Item = pool[i]
		options.append({
			"text": "%s - %s" % [item.name, item.description],
			"icon": _item_icon(item),
			"callback": func():
				arena.bench_items.add_new_item(item)
				then.call()
		})
	dialog.open("Escolha um componente", "Ele vai para o seu inventario (a esquerda).", options)


# ------------------------------------------------------------ eventos

func _show_event() -> void:
	var available := EVENT_LIST.events.filter(func(e): return not _used_events.has(e))
	if available.is_empty():
		_used_events.clear()
		available = EVENT_LIST.events.duplicate()
	var event: RunEvent = available[rng.randi_range(0, available.size() - 1)]
	_used_events.append(event)
	var options := []
	for option: RunEventOption in event.options:
		options.append({
			"text": option.text,
			"disabled": player_stats.gold < option.requires_gold,
			"callback": _resolve_event_option.bind(option),
		})
	dialog.open(event.title, event.description, options)


func _resolve_event_option(option: RunEventOption) -> void:
	var success := rng.randf() < option.success_chance
	var lines: PackedStringArray = []
	if success:
		lines.append(option.result_text)
		_change_gold(option.gold, lines)
		_change_hp(option.hp, lines)
		if option.xp > 0 and not player_stats.is_max_level():
			player_stats.xp += option.xp
			lines.append("+%s de XP" % option.xp)
		for i in option.components:
			var item: Item = ITEM_DB.components[rng.randi_range(0, ITEM_DB.components.size() - 1)]
			arena.bench_items.add_new_item(item)
			lines.append("Recebeu: [color=#9fd3ff]%s[/color]" % item.name)
		for i in option.combined_items:
			var item: Item = ITEM_DB.combined[rng.randi_range(0, ITEM_DB.combined.size() - 1)]
			arena.bench_items.add_new_item(item)
			lines.append("Recebeu: [color=#9fd3ff]%s[/color]" % item.name)
		if option.unit_cost > 0:
			var unit := _take_unit_from_pool(option.unit_cost)
			if unit:
				arena.unit_spawner.spawn_unit(unit)
				lines.append("Nova unidade: [color=#fafa82]%s[/color]" % unit.name)
	else:
		lines.append(option.fail_text)
		_change_gold(option.fail_gold, lines)
		_change_hp(option.fail_hp, lines)
	_update_hud()
	dialog.open("Resultado", "\n".join(lines), [{"text": "Continuar", "primary": true, "callback": _after_non_combat}])


func _take_unit_from_pool(cost: int) -> UnitStats:
	var pool := arena.shop.unit_pool
	var candidates := pool.unit_pool.filter(func(s: UnitStats): return s.gold_cost == cost)
	if candidates.is_empty():
		candidates = UNIT_POOL.available_units.filter(func(s: UnitStats): return s.gold_cost == cost)
		return candidates[rng.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else null
	var picked: UnitStats = candidates[rng.randi_range(0, candidates.size() - 1)]
	pool.unit_pool.erase(picked)
	return picked


func _change_gold(amount: int, lines: PackedStringArray) -> void:
	if amount == 0:
		return
	player_stats.gold = maxi(0, player_stats.gold + amount)
	lines.append(("[color=#ffd700]%+d de ouro[/color]" % amount))


func _change_hp(amount: int, lines: PackedStringArray) -> void:
	if amount == 0:
		return
	hp = clampi(hp + amount, 0, max_hp)
	var color := "7dff8a" if amount > 0 else "ff6b6b"
	lines.append("[color=#%s]%+d de vida[/color] (vida %s/%s)" % [color, amount, hp, max_hp])


func _after_non_combat() -> void:
	if hp <= 0:
		_game_over()
	else:
		_complete_node()


# ------------------------------------------------------------ loja

func _open_shop() -> void:
	var cfg := Balance.cfg
	_shop_offers.clear()
	var components := ITEM_DB.components.duplicate()
	components.shuffle()
	for i in mini(3, components.size()):
		_shop_offers.append({"item": components[i], "price": cfg.shop_component_price, "sold": false})
	if not ITEM_DB.combined.is_empty():
		_shop_offers.append({"item": ITEM_DB.combined[rng.randi_range(0, ITEM_DB.combined.size() - 1)],
			"price": cfg.shop_combined_price, "sold": false})
	_shop_offers.append({"item": null, "price": cfg.shop_repair_price, "sold": false})
	_show_shop_dialog()


func _show_shop_dialog() -> void:
	var options := []
	for offer: Dictionary in _shop_offers:
		var item: Item = offer.item
		var label: String
		if item:
			label = "%s ($%s) - %s" % [item.name, offer.price, item.description]
		else:
			label = "Reparo: +%s de vida ($%s)" % [Balance.cfg.shop_repair_hp, offer.price]
		if offer.sold:
			label = "[vendido] " + label
		elif player_stats.gold < offer.price:
			label += "  (ouro insuficiente)"
		elif not item and hp >= max_hp:
			label += "  (vida cheia)"
		options.append({
			"text": label,
			"icon": _item_icon(item) if item else null,
			"disabled": offer.sold or player_stats.gold < offer.price or (not item and hp >= max_hp),
			"keep_open": true,
			"callback": _buy_offer.bind(offer),
		})
	options.append({"text": "Sair da loja", "primary": true, "callback": _complete_node})
	dialog.open("Loja de Componentes", "Ouro: [color=#ffd700]%s[/color] - Vida: %s/%s" % [player_stats.gold, hp, max_hp], options)


func _buy_offer(offer: Dictionary) -> void:
	if offer.sold or player_stats.gold < offer.price:
		return
	player_stats.gold -= offer.price
	if offer.item:
		arena.bench_items.add_new_item(offer.item)
		offer.sold = true
	else:
		hp = mini(hp + Balance.cfg.shop_repair_hp, max_hp)
	_update_hud()
	_show_shop_dialog()


# ------------------------------------------------------------ descanso

func _show_rest() -> void:
	var cfg := Balance.cfg
	var heal := roundi(max_hp * cfg.rest_heal_percent)
	dialog.open("Descanso", "Um momento para respirar antes de seguir.", [
		{"text": "Recarregar baterias: +%s de vida" % heal, "callback": func():
			hp = mini(hp + heal, max_hp)
			_update_hud()
			_complete_node()},
		{"text": "Refatorar o codigo: +%s de XP" % cfg.rest_xp, "disabled": player_stats.is_max_level(), "callback": func():
			player_stats.xp += cfg.rest_xp
			_complete_node()},
	])


# ------------------------------------------------------------ fim da run

func _game_over() -> void:
	var floor_reached := current.floor_index + 1 if current else 0
	Progress.record_run_end(false, floor_reached)
	Progress.add_run_record(_build_run_record(false, floor_reached))
	dialog.open("Fim da run", "Sua vida acabou no andar %s de %s.\nO codigo nao compilou desta vez... ajuste as composicoes e tente outra vez!" % [
		floor_reached, Balance.cfg.run_floors], _end_options())


func _run_victory() -> void:
	Progress.record_run_end(true, Balance.cfg.run_floors)
	Progress.add_run_record(_build_run_record(true, Balance.cfg.run_floors))
	dialog.open("Ato 1 concluido!", "O [color=#ff6b6b]Ransomware[/color] foi descriptografado!\nVida restante: %s/%s - Ouro: %s - Nivel %s" % [
		hp, max_hp, player_stats.gold, player_stats.level], _end_options())


## Resumo da run para o histórico (menu > Extras > Runs anteriores).
func _build_run_record(victory: bool, floor_reached: int) -> Dictionary:
	# Time final (tabuleiro), do mais forte para o mais fraco.
	var team: Array = []
	for unit: Unit in arena.game_area.unit_grid.get_all_units():
		team.append({"name": unit.stats.name, "tier": unit.stats.tier, "cost": unit.stats.gold_cost})
	team.sort_custom(func(a, b): return a.tier * 10 + a.cost > b.tier * 10 + b.cost)
	# Composições ativas no fim.
	var traits: Array = []
	var counts := Trait.count_unique_units(arena.game_area.unit_grid.get_all_units().map(func(u: Unit): return u.stats))
	for t: Trait in counts:
		if t.is_active(counts[t]):
			traits.append("%s %s" % [t.name, counts[t]])
	# MVP: quem causou mais dano na run.
	var mvp := ""
	var mvp_damage := 0
	for unit_name: String in damage_log:
		if int(damage_log[unit_name]) > mvp_damage:
			mvp_damage = int(damage_log[unit_name])
			mvp = unit_name
	var total_damage := 0
	for value in damage_log.values():
		total_damage += int(value)
	return {
		"number": Progress.get_stat("runs"),
		"date": Time.get_datetime_string_from_system(false, true).substr(0, 16),
		"victory": victory,
		"floor": floor_reached,
		"floors": Balance.cfg.run_floors,
		"hp": maxi(hp, 0),
		"max_hp": max_hp,
		"level": player_stats.level,
		"gold": player_stats.gold,
		"gold_earned": gold_earned,
		"minutes": roundi((Time.get_ticks_msec() - _start_msec) / 60000.0),
		"wins": battles_won,
		"losses": battles_lost,
		"elites": elites_won,
		"best_streak": best_streak,
		"defeated_by": "" if victory else _last_defeat,
		"mvp": mvp,
		"mvp_damage": mvp_damage,
		"total_damage": total_damage,
		"team": team,
		"traits": traits,
		"nodes": nodes_visited,
	}


## Chamado pelo BattleUnit: soma o dano causado pelos personagens do jogador.
static func record_damage(unit_name: String, amount: int) -> void:
	damage_log[unit_name] = int(damage_log.get(unit_name, 0)) + amount


func _end_options() -> Array:
	return [
		{"text": "Nova run", "primary": true, "callback": func(): get_tree().reload_current_scene()},
		{"text": "Voltar ao menu", "primary": true, "callback": func(): get_tree().change_scene_to_file(MENU_SCENE)},
	]


# ------------------------------------------------------------ HUD

func _update_hud() -> void:
	if not hud or not is_inside_tree():
		return
	var cfg := Balance.cfg
	var floor_text := "Andar %s/%s" % [current.floor_index + 1, cfg.run_floors] if current else "Inicio"
	var interest := mini(player_stats.gold / maxi(cfg.interest_step, 1), cfg.interest_cap)
	var streak_text := ""
	if win_streak >= 2:
		streak_text = "%s vitorias seguidas" % win_streak
	elif loss_streak >= 2:
		streak_text = "%s derrotas seguidas" % loss_streak
	hud.update_info(maxi(hp, 0), max_hp, floor_text, interest, streak_text)


func _item_icon(item: Item) -> Texture2D:
	if not item:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/sprites/items.png")
	atlas.region = Rect2(Vector2(item.sprite_coordinates) * 32.0, Vector2(32, 32))
	return atlas
