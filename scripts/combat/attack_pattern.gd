class_name AttackPattern
extends Resource

enum Shape { COLUMN_CHARGE, CROSS_RAIN, HORIZONTAL_WAVE, VERTICAL_SWORDS, BOMBS, LANE_BARRAGE, SCYTHE_SWEEP, TILE_ERUPTION }

@export var display_name := "Column charge"
@export var shape: Shape = Shape.COLUMN_CHARGE
@export_range(0.05, 10.0) var warning_seconds := 0.7
@export_range(0.05, 10.0) var step_seconds := 0.14
@export_range(0.05, 10.0) var recovery_seconds := 0.7
@export_range(1, 1000) var damage := 30
@export var cracks_tiles := false
@export_range(0.1, 100.0) var projectile_speed := 10.0
@export_range(1, 16) var volley_count := 4
@export_range(1, 16) var row_count := 2
@export var decreasing_rows := false
@export_range(0, 8) var push_tiles := 0
@export_range(1, 1000) var bomb_hp := 40

func build_steps(target: Vector2i, origin: Vector2i, layout: ArenaLayout) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var direction := -1 if target.x < origin.x else 1
	var target_columns := layout.columns / 2 if layout.split_territories else layout.columns
	if shape == Shape.SCYTHE_SWEEP:
		var cells: Array[Vector2i] = []
		for column in range(maxi(0, target_columns - 2), target_columns):
			for row in range(maxi(0, target.y - 1), mini(layout.rows, target.y + 2)):
				cells.append(Vector2i(column, row))
		steps.append({"cells": cells, "field_kind": &"slash",
			"origin": Vector2i(target_columns, target.y), "facing": -1})
		return steps
	if shape == Shape.TILE_ERUPTION:
		for beat in range(3):
			var cells: Array[Vector2i] = []
			for x in range(2):
				for y in range(2):
					cells.append(Vector2i(wrapi(target.x + beat + x, 0, target_columns), wrapi(target.y + y, 0, layout.rows)))
			steps.append({"cells": cells, "field_kind": &"blast", "origin": origin, "facing": direction})
		return steps
	if shape == Shape.LANE_BARRAGE:
		for volley in range(volley_count):
			var row := wrapi(target.y + volley, 0, layout.rows)
			var cells: Array[Vector2i] = []
			for column in range(target_columns):
				cells.append(Vector2i(column, row))
			steps.append({"cells": cells, "shots": [{"origin": Vector2(origin.x, row), "direction": Vector2i(direction, 0)}]})
		return steps
	if shape == Shape.BOMBS:
		var cells: Array[Vector2i] = []
		for row in [0, layout.rows - 1]:
			for column in range(0 if layout.split_territories else 2, target_columns, 2):
				cells.append(Vector2i(column, row))
		steps.append({"cells": cells, "spawn_bombs": cells})
		steps.append({"cells": [cells[0]], "detonate": cells[0]})
		return steps
	if shape == Shape.VERTICAL_SWORDS:
		for volley in range(volley_count):
			var cells: Array[Vector2i] = []
			var shots: Array[Dictionary] = []
			for column in range(volley % 2, target_columns, 2):
				var down := (column / 2 + volley) % 2 == 0
				shots.append({"origin": Vector2(column, -0.4 if down else layout.rows - 0.6), "direction": Vector2i.DOWN if down else Vector2i.UP})
				for row in range(layout.rows):
					cells.append(Vector2i(column, row))
			steps.append({"cells": cells, "shots": shots})
		return steps
	if shape == Shape.HORIZONTAL_WAVE:
		for volley in range(volley_count):
			var cells: Array[Vector2i] = []
			var shots: Array[Dictionary] = []
			var height := maxi(1, row_count - volley) if decreasing_rows else row_count
			for offset in range(mini(height, layout.rows)):
				var row := wrapi(target.y + volley + offset, 0, layout.rows)
				shots.append({"origin": Vector2(origin.x, row), "direction": Vector2i(direction, 0)})
				for column in range(origin.x, -1 if direction < 0 else layout.columns, direction):
					if not layout.split_territories or column < target_columns:
						cells.append(Vector2i(column, row))
			steps.append({"cells": cells, "shots": shots, "push": Vector2i(direction, 0) * push_tiles if volley == 0 else Vector2i.ZERO})
		return steps
	if shape == Shape.CROSS_RAIN:
		var seeds: Array[Vector2i] = []
		for offset in [Vector2i.ZERO, Vector2i(2, -1), Vector2i(-2, 1)]:
			seeds.append(Vector2i(wrapi(target.x + offset.x, 0, target_columns), wrapi(target.y + offset.y, 0, layout.rows)))
		steps.append({"cells": seeds})
		for distance in [1, 2]:
			var cells: Array[Vector2i] = []
			for seed in seeds:
				for axis in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var cell: Vector2i = seed + axis * distance
					if layout.contains(cell) and (not layout.split_territories or cell.x < target_columns) and not cells.has(cell):
						cells.append(cell)
			steps.append({"cells": cells})
		return steps
	var last := 1 if direction < 0 else layout.columns - 2
	for column in range(origin.x, last + direction, direction):
		var cells: Array[Vector2i] = []
		for row in range(layout.rows):
			cells.append(Vector2i(column, row))
		steps.append({"cells": cells, "move": Vector2i(column, origin.y)})
	return steps

func kind() -> StringName:
	return [&"column_charge", &"cross_rain", &"horizontal_wave", &"vertical_swords", &"bombs", &"lane_barrage", &"scythe_sweep", &"tile_eruption"][shape]

func configuration_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if not Shape.values().has(shape):
		errors.append("Use a supported attack shape.")
	if warning_seconds <= 0 or recovery_seconds <= 0 or step_seconds <= 0 or damage < 1 or projectile_speed <= 0 or volley_count < 1 or row_count < 1 or push_tiles < 0 or bomb_hp < 1:
		errors.append("Attack patterns need positive windup, step, recovery and damage.")
	return errors
