class_name CombatProjectile
extends Node2D

@export var color := Color("ffe3a1")
@export var radius := 7.0

var grid_position := Vector2.ZERO
var direction := Vector2i.RIGHT
var speed := 10.0
var damage := 2
var team := 0
var impact_clip: StringName = &""

# Swept cardinal-grid collision prevents tunnelling even on a slow frame.
func advance(delta: float, fighters: Array[Node2D]) -> Node2D:
	var previous := grid_position
	var axis := Vector2(direction)
	grid_position += axis * speed * delta
	var nearest: Node2D
	var distance := INF
	for fighter in fighters:
		if fighter.team == team or fighter.hp <= 0:
			continue
		var offset := Vector2(fighter.cell) - previous
		var perpendicular := absf(offset.cross(axis))
		var along := offset.dot(axis)
		if perpendicular < 0.25 and along >= -0.25 and along <= speed * delta + 0.25 and along < distance:
			nearest = fighter
			distance = along
	return nearest

func snapshot() -> Dictionary:
	return {"position": grid_position, "direction": direction, "team": team}

func _draw() -> void:
	var axis := Vector2(direction)
	draw_line(-axis * radius * 2, axis * radius, color, 5.0)
	draw_circle(axis * radius, radius * 0.6, color)
