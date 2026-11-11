class_name AttackPattern
extends Resource

enum Shape { LANE_PROJECTILE, COLUMN_BLAST }

@export var display_name := "Lane shot"
@export var shape: Shape = Shape.LANE_PROJECTILE
@export_range(0.05, 10.0) var warning_seconds := 0.8
@export_range(0.05, 10.0) var recovery_seconds := 1.2
@export_range(1, 1000) var damage := 2
@export_range(0.1, 100.0) var projectile_speed := 10.0
@export_range(1, 8) var column_count := 2

func target_cells(target: Vector2i, layout: ArenaLayout) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if shape == Shape.LANE_PROJECTILE:
		for column in range(layout.columns):
			cells.append(Vector2i(column, target.y))
	else:
		for offset in range(mini(column_count, layout.columns)):
			for row in range(layout.rows):
				cells.append(Vector2i(wrapi(target.x + offset, 0, layout.columns), row))
	return cells

func kind() -> StringName:
	return &"lane" if shape == Shape.LANE_PROJECTILE else &"columns"
