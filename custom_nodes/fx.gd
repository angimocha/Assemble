class_name Fx
extends RefCounted
## Utilidades de combate e efeitos visuais simples (só tweens/labels;
## reaproveita sprites existentes, sem arte nova).

const STAR := preload("res://assets/sprites/star_particle.png")
const FONT := preload("res://assets/font/m5x7.ttf")

const COLOR_DAMAGE := Color("ff6b6b")
const COLOR_HEAL := Color("7dff8a")
const COLOR_SHIELD := Color("9fd3ff")
const COLOR_ELECTRIC := Color("fff35c")
const COLOR_HEAT := Color("ff8a3d")
const COLOR_INFO := Color("ffffff")
const COLOR_CRYPTO := Color("c07dff")


# ------------------------------------------------------------ consultas

static func is_alive(unit: Variant) -> bool:
	return is_instance_valid(unit) and unit is BattleUnit and not unit.is_queued_for_deletion() \
		and unit.stats and unit.stats.health > 0


static func get_enemies(unit: BattleUnit) -> Array[BattleUnit]:
	return _alive_in_group(unit, UnitStats.TARGET[unit.stats.team])


static func get_allies(unit: BattleUnit, include_self := true) -> Array[BattleUnit]:
	var allies := _alive_in_group(unit, UnitStats.ALLIES[unit.stats.team])
	if not include_self:
		allies.erase(unit)
	return allies


static func in_radius(units: Array[BattleUnit], center: Vector2, radius_tiles: float) -> Array[BattleUnit]:
	var radius := radius_tiles * Arena.CELL_SIZE.x
	return units.filter(func(u: BattleUnit) -> bool:
		return u.global_position.distance_to(center) <= radius)


static func lowest_health(units: Array[BattleUnit], by_percent := true) -> BattleUnit:
	var best: BattleUnit = null
	var best_value := INF
	for u in units:
		var value: float = u.stats.get_health_percentage() if by_percent else float(u.stats.health)
		if value < best_value:
			best_value = value
			best = u
	return best


static func farthest(from: Vector2, units: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	var best_dist := -1.0
	for u in units:
		var d := from.distance_squared_to(u.global_position)
		if d > best_dist:
			best_dist = d
			best = u
	return best


static func closest(from: Vector2, units: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	var best_dist := INF
	for u in units:
		var d := from.distance_squared_to(u.global_position)
		if d < best_dist:
			best_dist = d
			best = u
	return best


static func _alive_in_group(node: Node, group: String) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	if not node.is_inside_tree():
		return result
	for n: Node in node.get_tree().get_nodes_in_group(group):
		if is_alive(n):
			result.append(n)
	return result


# ------------------------------------------------------------ efeitos de jogo

## Curto-Circuito (GDD): dano em área + inimigos "travam" (atordoados) por um tempo.
static func short_circuit(source: BattleUnit, center: Vector2, radius_tiles: float, damage: int) -> void:
	if not is_alive(source):
		return
	sparks(source, center, COLOR_ELECTRIC, radius_tiles)
	var stun := Balance.cfg.short_circuit_stun
	for enemy in in_radius(get_enemies(source), center, radius_tiles):
		enemy.take_damage(damage, source, true)
		if is_alive(enemy):
			enemy.stun(stun)
			float_text(enemy, enemy.global_position, "travou!", COLOR_ELECTRIC)


# ------------------------------------------------------------ visuais

static func float_text(node: Node, pos: Vector2, text: String, color := COLOR_INFO) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.z_index = 100
	label.position = pos + Vector2(-20, -40)
	label.custom_minimum_size = Vector2(40, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.get_tree().root.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 14, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tween.tween_callback(label.queue_free)


## Explosão de estrelinhas coloridas (usa star_particle.png já existente).
static func sparks(node: Node, center: Vector2, color: Color, radius_tiles := 1.0, count := 10) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var radius := radius_tiles * Arena.CELL_SIZE.x
	for i in count:
		var s := Sprite2D.new()
		s.texture = STAR
		s.modulate = color
		s.z_index = 50
		s.global_position = center
		s.scale = Vector2.ONE * randf_range(0.6, 1.1)
		node.get_tree().root.add_child(s)
		var angle := TAU * i / count + randf() * 0.4
		var target := center + Vector2.from_angle(angle) * radius * randf_range(0.6, 1.0)
		var tween := s.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(s, "global_position", target, 0.3)
		tween.parallel().tween_property(s, "modulate:a", 0.0, 0.35)
		tween.tween_callback(s.queue_free)


## Pisca o sprite da unidade numa cor.
static func flash(unit: BattleUnit, color: Color, duration := 0.3) -> void:
	if not is_alive(unit):
		return
	var skin := unit.skin
	skin.self_modulate = color
	var tween := unit.create_tween()
	tween.tween_property(skin, "self_modulate", Color.WHITE, duration)
