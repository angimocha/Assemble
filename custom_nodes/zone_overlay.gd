class_name ZoneOverlay
extends Node2D
## Camada desenhada por cima do tabuleiro (sem alterar o tilemap) que mostra
## de quem é cada tile enquanto o jogador arrasta uma unidade:
## - lado inimigo: "barreira" vermelha pulsando;
## - lado do jogador: contorno verde.

const ENEMY_FILL := Color(1.0, 0.15, 0.15, 0.22)
const ENEMY_LINE := Color(1.0, 0.3, 0.3, 0.85)
const PLAYER_FILL := Color(0.3, 1.0, 0.4, 0.07)
const PLAYER_LINE := Color(0.45, 1.0, 0.55, 0.8)

## Tamanho do tabuleiro inteiro (tiles) e da área do jogador.
var board_size := Vector2i(10, 7)
var player_size := Vector2i(4, 7)
var _pulse := 0.0


func _ready() -> void:
	visible = false


func show_zones() -> void:
	_pulse = 0.0
	visible = true
	queue_redraw()


func hide_zones() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta * 5.0
	queue_redraw()


func _draw() -> void:
	var cell := Arena.CELL_SIZE
	var glow := 0.75 + 0.25 * sin(_pulse)

	# Lado do jogador
	var player_rect := Rect2(Vector2.ZERO, Vector2(player_size) * cell)
	draw_rect(player_rect, PLAYER_FILL)
	draw_rect(player_rect.grow(-1), PLAYER_LINE, false, 2.0)

	# Lado inimigo: preenchimento + hachura diagonal em cada tile + borda
	var enemy_origin := Vector2(player_size.x, 0) * cell
	var enemy_rect := Rect2(enemy_origin, Vector2(board_size.x - player_size.x, board_size.y) * cell)
	var fill := ENEMY_FILL
	fill.a *= glow
	draw_rect(enemy_rect, fill)
	var line := ENEMY_LINE
	line.a *= glow
	for x in range(player_size.x, board_size.x):
		for y in board_size.y:
			var top_left := Vector2(x, y) * cell
			draw_line(top_left + Vector2(4, cell.y - 4), top_left + Vector2(cell.x - 4, 4), Color(line, line.a * 0.35), 1.0)
	draw_rect(enemy_rect.grow(-1), line, false, 2.0)
	# Linha da "barreira" entre os dois lados
	draw_line(enemy_origin, enemy_origin + Vector2(0, board_size.y * cell.y), line, 3.0)
