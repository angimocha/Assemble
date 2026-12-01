class_name TeamMarker
extends Node2D
## Aro colorido no chão, embaixo da unidade, para separar aliados de inimigos
## no meio da batalha (azul = seu time, vermelho = inimigo).
## Desenhado por código: não mexe na arte dos personagens.

const PLAYER_COLOR := Color("4fb3ff")
const ENEMY_COLOR := Color("ff4a4a")
const RADIUS := Vector2(13, 5)
const FEET_OFFSET := 13.0
const SEGMENTS := 24

var color := PLAYER_COLOR
var size_scale := 1.0
var _time := 0.0


func setup(team: UnitStats.Team, visual_scale: float) -> void:
	color = ENEMY_COLOR if team == UnitStats.Team.ENEMY else PLAYER_COLOR
	size_scale = maxf(visual_scale, 1.0)
	position = Vector2(0, FEET_OFFSET * size_scale)
	queue_redraw()


func _process(delta: float) -> void:
	# Pulso leve para chamar a atenção sem poluir a tela.
	_time += delta
	modulate.a = 0.8 + 0.2 * sin(_time * 4.0)


func _draw() -> void:
	var r := RADIUS * size_scale
	var points := PackedVector2Array()
	for i in SEGMENTS + 1:
		var angle := TAU * i / SEGMENTS
		points.append(Vector2(cos(angle) * r.x, sin(angle) * r.y))
	var fill := color
	fill.a = 0.35
	draw_colored_polygon(points.slice(0, SEGMENTS), fill)
	draw_polyline(points, color, 2.0, true)
