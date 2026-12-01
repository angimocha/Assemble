@icon("res://assets/icons/hurtbox_icon.svg")
class_name HurtBox
extends Area2D

signal hurt(damage: int, source: Node)


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(hitbox: Area2D) -> void:
	if not hitbox is HitBox:
		return
	
	var source: Node = (hitbox as HitBox).source if is_instance_valid((hitbox as HitBox).source) else null
	hurt.emit((hitbox as HitBox).damage, source)
