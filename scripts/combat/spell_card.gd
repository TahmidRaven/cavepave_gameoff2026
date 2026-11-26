class_name SpellCard
extends Resource

enum Effect { BOLT, BURST, POWER, SHIELD, HEAL, STRIKE, SLASH, BLAST, TRAP }

@export var id: StringName
@export var display_name := "Spell"
@export_multiline var description := ""
@export var effect: Effect = Effect.BOLT
@export_range(0, 20) var mana_cost := 1
@export_range(0, 1000) var amount := 5
@export_range(0.1, 100.0) var projectile_speed := 16.0
@export_range(0.02, 1.0) var shot_interval := 0.06
@export_range(1, 16) var forward_tiles := 4
@export_range(0, 3) var area_radius := 0
@export_range(0.0, 5.0) var windup_seconds := 0.0
@export_range(0.1, 15.0) var duration_seconds := 5.0
@export_range(0.0, 5.0) var root_seconds := 0.0
@export var color := Color("a1b2ea")

func snapshot() -> Dictionary:
	return {"id": id, "name": display_name, "cost": mana_cost,
		"description": description, "effect": effect, "color": color, "forward_tiles": forward_tiles,
		"area_radius": area_radius, "windup_seconds": windup_seconds, "root_seconds": root_seconds}

func target_cells(origin: Vector2i, facing: int, layout: ArenaLayout) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if effect == Effect.SLASH:
		for distance in range(1, forward_tiles + 1):
			for row in range(-area_radius, area_radius + 1):
				var cell := origin + Vector2i(facing * distance, row)
				if layout.contains(cell):
					cells.append(cell)
	elif effect in [Effect.STRIKE, Effect.BLAST, Effect.TRAP]:
		var center := origin + Vector2i(facing * forward_tiles, 0)
		for x in range(-area_radius, area_radius + 1):
			for y in range(-area_radius, area_radius + 1):
				var cell := center + Vector2i(x, y)
				if absi(x) + absi(y) <= area_radius and layout.contains(cell):
					cells.append(cell)
	return cells
