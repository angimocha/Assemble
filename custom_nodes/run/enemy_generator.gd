class_name EnemyGenerator
extends RefCounted
## Monta composições inimigas com os próprios personagens do jogo.
## - Orçamento por andar (custo × 3^(tier-1)), quantidade e custo máximo
##   vêm de BalanceConfig (grupo "Inimigos").
## - Cada andar tem uma família-tema (sinergia coerente, ativa os bônus).
## - Posicionamento: tanques/lutadores na frente, assassinos no meio,
##   suportes e atiradores atrás; linhas centrais primeiro.

const BOSS := preload("res://data/units/boss/ransomware.tres")
const BOSS_TILE := Vector2i(8, 3)
## Colunas do lado inimigo (o jogador usa 0-3).
const FRONT := 5
const MID := 6
const BACK_SUPPORT := 8
const BACK_RANGED := 9
const ROW_ORDER: Array[int] = [3, 2, 4, 1, 5, 0, 6]


static func generate(floor_index: int, type: RunNode.Type, pool: Array[UnitStats],
		item_db: ItemDB, rng: RandomNumberGenerator) -> Array:
	var cfg := Balance.cfg
	var budget: float = Balance.pick(cfg.enemy_budget_per_floor, floor_index, 2)
	var max_units: int = Balance.pick(cfg.enemy_units_per_floor, floor_index, 2)
	var max_cost: int = Balance.pick(cfg.enemy_max_cost_per_floor, floor_index, 1)
	if type == RunNode.Type.ELITE:
		budget *= cfg.elite_budget_multiplier
		max_units += 1
		max_cost = mini(max_cost + 1, 4)
	if type == RunNode.Type.BOSS:
		budget *= 0.5  # escolta; o chefe é a ameaça principal
		max_units = maxi(2, max_units - 2)

	var candidates := pool.filter(func(s: UnitStats): return not s.is_summon and s.gold_cost <= max_cost)
	if candidates.is_empty():
		candidates = pool.duplicate()
	var theme := _pick_theme(candidates, rng)

	# 1) escolhe as unidades
	var picks: Array[Dictionary] = []
	var remaining := budget
	while picks.size() < max_units:
		var affordable := candidates.filter(func(s: UnitStats): return s.gold_cost <= remaining)
		if affordable.is_empty():
			break
		var themed := affordable.filter(func(s: UnitStats): return theme and s.traits.has(theme))
		var source: Array = themed if not themed.is_empty() and rng.randf() < cfg.enemy_theme_chance else affordable
		var stats: UnitStats = source[rng.randi_range(0, source.size() - 1)]
		picks.append({"stats": stats, "tier": 1})
		remaining -= stats.gold_cost
	if picks.is_empty():
		var cheapest: UnitStats = candidates.reduce(func(a, b): return a if a.gold_cost <= b.gold_cost else b)
		picks.append({"stats": cheapest, "tier": 1})

	# 2) sobe tiers com o orçamento que sobrou (tier 3 só no fim do ato)
	var max_tier := 3 if floor_index >= 6 else 2
	var upgraded := true
	while upgraded:
		upgraded = false
		picks.shuffle()
		for pick: Dictionary in picks:
			var cost: int = pick.stats.gold_cost * (3 ** pick.tier) - pick.stats.gold_cost * (3 ** (pick.tier - 1))
			if pick.tier < max_tier and cost <= remaining:
				pick.tier += 1
				remaining -= cost
				upgraded = true
				break

	# 3) itens para elites
	if type == RunNode.Type.ELITE and item_db and not item_db.components.is_empty():
		picks.sort_custom(func(a, b): return a.stats.gold_cost * a.tier > b.stats.gold_cost * b.tier)
		for i in cfg.elite_items:
			var pick: Dictionary = picks[i % picks.size()]
			if not pick.has("items"):
				pick["items"] = []
			pick["items"].append(item_db.components[rng.randi_range(0, item_db.components.size() - 1)])

	# 4) posicionamento
	var used := {}
	if type == RunNode.Type.BOSS:
		used[BOSS_TILE] = true
	for pick: Dictionary in picks:
		pick["tile"] = _place(pick.stats, used)

	if type == RunNode.Type.BOSS:
		picks.append({"stats": BOSS, "tier": 1, "tile": BOSS_TILE})
	return picks


static func _pick_theme(candidates: Array, rng: RandomNumberGenerator) -> Trait:
	var families: Array[Trait] = []
	for stats: UnitStats in candidates:
		for t: Trait in stats.traits:
			if not t.is_role and not families.has(t):
				families.append(t)
	if families.is_empty():
		return null
	return families[rng.randi_range(0, families.size() - 1)]


static func _preferred_column(stats: UnitStats) -> int:
	var role := stats.get_role_trait()
	var role_name := role.name if role else ""
	# Imóveis de alcance curto precisam ficar na frente para alcançar alguém.
	if stats.immobile and stats.attack_range < 5:
		return FRONT
	match role_name:
		"Tanque", "Lutador":
			return FRONT
		"Assassino":
			return MID
		"Suporte":
			return BACK_SUPPORT
		"Atirador":
			return BACK_RANGED
	return FRONT if stats.is_melee() else BACK_SUPPORT


static func _place(stats: UnitStats, used: Dictionary) -> Vector2i:
	var column := _preferred_column(stats)
	# tenta a coluna preferida e depois as vizinhas
	for offset in [0, 1, -1, 2, -2, 3]:
		var col: int = column + offset
		if col < FRONT or col > BACK_RANGED:
			continue
		for row in ROW_ORDER:
			var tile := Vector2i(col, row)
			if not used.has(tile):
				used[tile] = true
				return tile
	return Vector2i(FRONT, 3)
