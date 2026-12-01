class_name BalanceConfig
extends Resource
## Valores globais de balanceamento (mecânicas, economia, run, inimigos).
## Os valores de cada personagem/item/trait ficam nos próprios .tres.
## Edite o arquivo data/balance/balance_config.tres no Inspector.

@export_group("Combate")
## Multiplicador de dano de um acerto crítico.
@export var crit_multiplier := 1.5
## Mana ganha ao receber dano (por golpe sofrido).
@export var mana_on_hit_taken := 3
## Tempo máximo de uma batalha normal (s). Ao estourar, o jogador perde.
@export var battle_time_limit := 75.0
## Tempo máximo da batalha contra o chefe (s).
@export var boss_battle_time_limit := 120.0
## Redução de armadura por acúmulo de "Roer os fios" (K9).
@export var armor_shred_per_stack := 1
@export var armor_shred_max_stacks := 5

@export_group("Superaquecimento")
## Calor ganho por ataque (0-100).
@export var overheat_heat_per_attack := 12.0
## Bônus máximo de vel. de ataque com a barra cheia (0.6 = +60%).
@export var overheat_max_attack_speed_bonus := 0.6
## Tempo parado em Thermal Throttling (s).
@export var overheat_throttle_duration := 2.5
## Dano da explosão térmica por tier.
@export var overheat_explosion_damage: Array[int] = [10, 16, 26]
## Raio da explosão em tiles.
@export var overheat_explosion_radius_tiles := 1.6

@export_group("Curto-Circuito")
## Tempo que os inimigos atingidos ficam "travados" (s).
@export var short_circuit_stun := 1.0

@export_group("Solda Fria")
## Chance de a habilidade falhar (0-1).
@export var loose_connection_fail_chance := 0.2
## Chance de lançar a habilidade duas vezes sem gastar mana (0-1).
@export var loose_connection_double_chance := 0.25

@export_group("Run")
@export var run_start_hp := 30
@export var run_start_gold := 15
@export var run_start_level := 2
## Andares do Ato 1 (o último é o chefe; o penúltimo é sempre descanso).
@export var run_floors := 10
## Faixas (linhas) do mapa.
@export var run_lanes := 5
## Quantos caminhos são traçados para gerar o mapa.
@export var run_paths := 4
## A partir de qual andar elites/descanso podem aparecer.
@export var run_elite_min_floor := 3
@export var run_rest_min_floor := 3
## Pesos dos tipos de nó nos andares "livres".
@export var weight_battle := 45
@export var weight_elite := 13
@export var weight_event := 20
@export var weight_shop := 12
@export var weight_rest := 10

@export_group("Economia")
## Ouro ganho após cada combate.
@export var income_base := 8
## +1 de ouro a cada X guardados.
@export var interest_step := 10
## Teto dos juros.
@export var interest_cap := 5
## Bônus por vencer o combate.
@export var win_bonus := 2
## Bônus por sequência (índice = tamanho da sequência; o último vale para sequências maiores).
@export var streak_bonus: Array[int] = [0, 0, 1, 2, 3, 4]
## Ouro extra por andar (andar × valor, arredondado para baixo): lutas finais pagam mais.
@export var income_per_floor := 0.5
## Custo do reroll da loja de unidades.
@export var reroll_cost := 2
## XP ganha automaticamente após cada combate.
@export var xp_per_combat := 2
## Reroll da loja de unidades grátis após cada combate.
@export var free_reroll_after_combat := true

@export_group("Derrota")
@export var loss_base_damage := 2
## Dano extra por tier de cada inimigo que sobreviveu.
@export var loss_damage_per_enemy_tier := 1
## Dano extra por andar.
@export var loss_damage_per_floor := 0.5
## Dano máximo de uma derrota comum (o chefe usa boss_loss_damage).
@export var loss_damage_cap := 10
@export var boss_loss_damage := 10

@export_group("Recompensas")
## Chance de um componente após vencer uma batalha normal.
@export var battle_item_drop_chance := 0.5
@export var elite_bonus_gold := 6
## Quantas opções de componente a elite oferece.
@export var elite_item_choices := 3
@export var rest_heal_percent := 0.3
@export var rest_xp := 6
@export var shop_component_price := 3
@export var shop_combined_price := 8
@export var shop_repair_price := 3
@export var shop_repair_hp := 5

@export_group("Inimigos")
## Orçamento (soma de custo × 3^(tier-1)) por andar.
@export var enemy_budget_per_floor: Array[int] = [2, 3, 5, 7, 9, 12, 14, 17, 19, 16]
## Quantidade máxima de inimigos por andar.
@export var enemy_units_per_floor: Array[int] = [2, 2, 3, 3, 4, 4, 5, 5, 6, 4]
## Custo máximo das unidades inimigas por andar.
@export var enemy_max_cost_per_floor: Array[int] = [1, 2, 2, 3, 3, 3, 4, 4, 4, 4]
@export var elite_budget_multiplier := 1.5
## Itens (componentes) dados a uma elite.
@export var elite_items := 2
## Chance (0-1) de o inimigo seguir a família-tema do andar.
@export var enemy_theme_chance := 0.6

@export_group("Chefe")
@export var boss_encrypt_interval := 7.0
@export var boss_encrypt_targets := 2
@export var boss_encrypt_duration := 3.0
## Redução de vel. de ataque das unidades criptografadas.
@export var boss_encrypt_attack_speed_penalty := 0.3
@export var boss_summon_interval := 9.0
@export var boss_summon_count := 2
@export var boss_max_minions := 4
## Escudo do "Backup Criptografado" (fração da vida máxima).
@export var boss_backup_shield := 0.3
@export var boss_enrage_attack_speed := 0.5
