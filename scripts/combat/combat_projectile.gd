class_name CombatProjectile
extends Node2D

@export var color := Color("ffe3a1")
@export var radius := 7.0

var grid_position := Vector2.ZERO
var direction := 1
var speed := 10.0
var damage := 2
var team := 0

# Swept grid collision, not pixel overlap: a fast projectile cannot tunnel through
# a fighter at low frame rates. Shift deliberately never transforms this path.
func advance(delta: float, fighters: Array[CombatFighter]) -> CombatFighter:
	var previous := grid_position.x
	grid_position.x += direction * speed * delta
	var nearest: CombatFighter
	var distance := INF
	for fighter in fighters:
		if fighter.team == team or fighter.hp <= 0 or fighter.cell.y != int(grid_position.y):
			continue
		var along := (fighter.cell.x - previous) * direction
		if along >= -0.25 and along <= absf(grid_position.x - previous) + 0.25 and along < distance:
			nearest = fighter
			distance = along
	return nearest

func snapshot() -> Dictionary:
	return {"position": grid_position, "direction": direction, "team": team}

func _draw() -> void:
	draw_line(Vector2(-direction * radius * 2, 0), Vector2.ZERO, color.darkened(0.4), radius)
	draw_circle(Vector2.ZERO, radius, color)
