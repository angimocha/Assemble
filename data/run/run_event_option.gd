class_name RunEventOption
extends Resource
## Uma escolha de um evento da run. Efeitos com 0 são ignorados.

@export var text: String
## Ouro mínimo para poder escolher (ex.: opções que custam ouro).
@export var requires_gold := 0
## Chance de sucesso (1 = sempre). Se falhar, aplica os efeitos de falha.
@export_range(0.0, 1.0) var success_chance := 1.0

@export_group("Sucesso")
@export_multiline var result_text: String
@export var gold := 0
@export var hp := 0
@export var xp := 0
## Componentes aleatórios recebidos.
@export var components := 0
## Itens combinados aleatórios recebidos.
@export var combined_items := 0
## Recebe uma unidade aleatória deste custo (0 = nenhuma).
@export var unit_cost := 0

@export_group("Falha")
@export_multiline var fail_text: String
@export var fail_gold := 0
@export var fail_hp := 0
