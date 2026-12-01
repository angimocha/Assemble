class_name Balance
extends RefCounted
## Acesso global à configuração de balanceamento: Balance.cfg.<valor>

static var cfg: BalanceConfig = preload("res://data/balance/balance_config.tres")


## Lê um índice de um Array de balanceamento, repetindo o último valor se faltar.
static func pick(values: Array, index: int, fallback: Variant = 0) -> Variant:
	if values.is_empty():
		return fallback
	return values[clampi(index, 0, values.size() - 1)]
