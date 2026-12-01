class_name Progress
extends RefCounted
## Progresso salvo entre runs (metaprogressão de roguelite).
## Arquivo: user://progresso.json
## - personagens descobertos (comprados/recebidos) e o maior tier alcançado
## - composições ativadas em batalha e o maior nível alcançado
## - histórico: runs, vitórias, melhor andar, chefes derrotados

const SAVE_PATH := "user://progresso.json"

## false = não grava nada (os testes automáticos desligam).
static var enabled := true
static var _data: Dictionary = {}
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_data = {"units": {}, "traits": {}, "runs": 0, "victories": 0, "best_floor": 0, "bosses": 0}
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for key in parsed:
			_data[key] = parsed[key]


static func save() -> void:
	_ensure_loaded()
	if not enabled:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_data, "\t"))


# ------------------------------------------------------------ personagens

static func discover_unit(stats: UnitStats) -> void:
	if not stats or stats.is_summon:
		return
	_ensure_loaded()
	var units: Dictionary = _data.units
	var best := int(units.get(stats.name, 0))
	if stats.tier > best:
		units[stats.name] = stats.tier
		save()


static func is_unit_known(unit_name: String) -> bool:
	_ensure_loaded()
	return _data.units.has(unit_name)


## Maior tier (estrelas) já alcançado com o personagem (0 = nunca teve).
static func best_tier(unit_name: String) -> int:
	_ensure_loaded()
	return int(_data.units.get(unit_name, 0))


static func known_unit_count() -> int:
	_ensure_loaded()
	return _data.units.size()


# ------------------------------------------------------------ itens

## Item obtido ou montado pelo jogador.
static func discover_item(item: Item) -> void:
	if not item:
		return
	_ensure_loaded()
	var items: Dictionary = _data.get("items", {})
	if not items.has(str(item.id)):
		items[str(item.id)] = true
		_data["items"] = items
		save()


static func is_item_known(item: Item) -> bool:
	_ensure_loaded()
	return _data.get("items", {}).has(str(item.id))


static func known_item_count() -> int:
	_ensure_loaded()
	return _data.get("items", {}).size()


# ------------------------------------------------------------ composições

## Registra os níveis ativos das composições do time do jogador numa batalha.
static func record_traits(counts: Dictionary) -> void:
	_ensure_loaded()
	var changed := false
	for unit_trait: Trait in counts:
		var level := unit_trait.unit_requirements.filter(func(req: int): return counts[unit_trait] >= req).size()
		if level > int(_data.traits.get(unit_trait.name, 0)):
			_data.traits[unit_trait.name] = level
			changed = true
	if changed:
		save()


## Maior nível já ativado (0 = bloqueada).
static func trait_level(trait_name: String) -> int:
	_ensure_loaded()
	return int(_data.traits.get(trait_name, 0))


static func known_trait_count() -> int:
	_ensure_loaded()
	return _data.traits.size()


# ------------------------------------------------------------ histórico

static func record_run_start() -> void:
	_ensure_loaded()
	_data.runs = int(_data.runs) + 1
	save()


static func record_run_end(victory: bool, floor_reached: int) -> void:
	_ensure_loaded()
	_data.best_floor = maxi(int(_data.best_floor), floor_reached)
	if victory:
		_data.victories = int(_data.victories) + 1
		_data.bosses = int(_data.bosses) + 1
	save()


## Quantas runs ficam guardadas no histórico.
const MAX_HISTORY := 20


## Guarda o resumo de uma run (as mais recentes primeiro).
static func add_run_record(record: Dictionary) -> void:
	_ensure_loaded()
	var history: Array = _data.get("history", [])
	history.push_front(record)
	if history.size() > MAX_HISTORY:
		history.resize(MAX_HISTORY)
	_data["history"] = history
	save()


static func get_history() -> Array:
	_ensure_loaded()
	return _data.get("history", [])


static func get_stat(key: String) -> int:
	_ensure_loaded()
	return int(_data.get(key, 0))
