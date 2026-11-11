class_name SpellCard
extends Resource

enum Effect { BOLT, BURST, POWER, SHIELD, HEAL, STRIKE }

@export var id: StringName
@export var display_name := "Spell"
@export_multiline var description := ""
@export var effect: Effect = Effect.BOLT
@export_range(0, 20) var mana_cost := 1
@export_range(0, 1000) var amount := 5
@export_range(0.1, 100.0) var projectile_speed := 16.0
@export_range(0.02, 1.0) var shot_interval := 0.06
@export_range(1, 16) var forward_tiles := 4
@export var color := Color("a1b2ea")

func snapshot() -> Dictionary:
	return {"id": id, "name": display_name, "cost": mana_cost,
		"description": description, "effect": effect, "color": color}
