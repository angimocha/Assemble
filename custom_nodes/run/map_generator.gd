class_name MapGenerator
extends RefCounted
## Gera o mapa do Ato 1 (estilo Slay the Spire / Mewgenics): vários caminhos
## que se cruzam e se separam, andar a andar, até o chefe.
## - andar 0: sempre batalha
## - penúltimo andar: sempre descanso
## - último andar: chefe (um único nó, ligado a todos do andar anterior)


static func generate(cfg: BalanceConfig, rng: RandomNumberGenerator) -> Array[RunNode]:
	var floors := maxi(cfg.run_floors, 4)
	var lanes := maxi(cfg.run_lanes, 2)
	var nodes: Array[RunNode] = []
	var grid := {}  # Vector2i(floor, lane) -> RunNode

	var get_node := func(f: int, l: int) -> RunNode:
		var key := Vector2i(f, l)
		if not grid.has(key):
			var node := RunNode.new(nodes.size(), f, l)
			grid[key] = node
			nodes.append(node)
		return grid[key]

	# Caminhos: começam em faixas distintas (quando possível) e andam ±1 faixa por andar.
	var start_lanes := range(lanes)
	start_lanes.shuffle()
	var last_regular := floors - 2  # penúltimo andar (descanso)
	for p in cfg.run_paths:
		var lane: int = start_lanes[p % lanes] if p < lanes else rng.randi_range(0, lanes - 1)
		for f in range(0, last_regular):
			var node: RunNode = get_node.call(f, lane)
			var next_lane := clampi(lane + rng.randi_range(-1, 1), 0, lanes - 1)
			var next_node: RunNode = get_node.call(f + 1, next_lane)
			if not node.next.has(next_node.id):
				node.next.append(next_node.id)
			lane = next_lane

	# Chefe
	var boss := RunNode.new(nodes.size(), floors - 1, lanes / 2)
	boss.type = RunNode.Type.BOSS
	nodes.append(boss)
	for node in nodes:
		if node.floor_index == last_regular:
			node.next = [boss.id]

	_assign_types(nodes, cfg, rng, last_regular)
	return nodes


static func _assign_types(nodes: Array[RunNode], cfg: BalanceConfig, rng: RandomNumberGenerator, rest_floor: int) -> void:
	var parents := {}
	for node in nodes:
		for child_id in node.next:
			if not parents.has(child_id):
				parents[child_id] = []
			parents[child_id].append(node)

	# Processa em ordem de andar para checar o tipo dos "pais".
	var ordered := nodes.duplicate()
	ordered.sort_custom(func(a: RunNode, b: RunNode): return a.floor_index < b.floor_index)
	var shop_count := 0
	for node: RunNode in ordered:
		if node.type == RunNode.Type.BOSS:
			continue
		if node.floor_index == 0:
			node.type = RunNode.Type.BATTLE
			continue
		if node.floor_index == rest_floor:
			node.type = RunNode.Type.REST
			continue
		var parent_types := []
		for parent: RunNode in parents.get(node.id, []):
			parent_types.append(parent.type)
		node.type = _roll_type(node.floor_index, rest_floor, parent_types, cfg, rng)
		if node.type == RunNode.Type.SHOP:
			shop_count += 1

	# Garante pelo menos uma loja e uma elite no ato.
	if shop_count == 0:
		_force_type(nodes, RunNode.Type.SHOP, 2, rest_floor, rng)
	if not nodes.any(func(n: RunNode): return n.type == RunNode.Type.ELITE):
		_force_type(nodes, RunNode.Type.ELITE, cfg.run_elite_min_floor, rest_floor, rng)


static func _force_type(nodes: Array[RunNode], type: RunNode.Type, min_floor: int, rest_floor: int, rng: RandomNumberGenerator) -> void:
	var candidates := nodes.filter(func(n: RunNode):
		return n.type == RunNode.Type.BATTLE and n.floor_index >= min_floor and n.floor_index < rest_floor)
	if not candidates.is_empty():
		(candidates[rng.randi_range(0, candidates.size() - 1)] as RunNode).type = type


static func _roll_type(floor_index: int, rest_floor: int, parent_types: Array, cfg: BalanceConfig, rng: RandomNumberGenerator) -> RunNode.Type:
	var options := {
		RunNode.Type.BATTLE: cfg.weight_battle,
		RunNode.Type.EVENT: cfg.weight_event,
		RunNode.Type.SHOP: cfg.weight_shop,
	}
	if floor_index >= cfg.run_elite_min_floor:
		options[RunNode.Type.ELITE] = cfg.weight_elite
	# Sem descanso colado no andar de descanso fixo.
	if floor_index >= cfg.run_rest_min_floor and floor_index < rest_floor - 1:
		options[RunNode.Type.REST] = cfg.weight_rest
	# Evita repetir loja/descanso/elite em sequência.
	for t in [RunNode.Type.SHOP, RunNode.Type.REST, RunNode.Type.ELITE]:
		if parent_types.has(t):
			options.erase(t)

	var total := 0
	for w: int in options.values():
		total += w
	var roll := rng.randi_range(1, maxi(total, 1))
	for t: RunNode.Type in options:
		roll -= options[t]
		if roll <= 0:
			return t
	return RunNode.Type.BATTLE
