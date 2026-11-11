class_name CombatBomb
extends Node2D

@export var color := Color("f5c875")
@export var radius := 18.0

var cell := Vector2i.ZERO
var hp := 40
var team := 2
var damage := 40
var projectile_speed := 8.0

func take_hit(amount: int) -> void:
	hp = maxi(0, hp - amount)
	queue_redraw()

func snapshot() -> Dictionary:
	return {"cell": cell, "hp": hp}

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color("55482b"))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 24, color, 3.0)
	draw_line(Vector2(-radius * 0.6, 0), Vector2(radius * 0.6, 0), color, 4.0)
	draw_line(Vector2(0, -radius * 0.6), Vector2(0, radius * 0.6), color, 4.0)
