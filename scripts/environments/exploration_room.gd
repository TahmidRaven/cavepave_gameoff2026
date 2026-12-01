@tool
class_name ExplorationRoom
extends Node2D

@export var display_name := "Village"
@export var biome: StringName = &"forest"
@export var movement_bounds := Rect2(70, 180, 1660, 740)
@export var camera_bounds := Rect2(0, 0, 1800, 1000)
@export var music: AudioStream
@export var ambience: AudioStream
@export var exits: Array[WorldExit] = []
@export var canopy_paths: Array[NodePath] = []
@export var encounter_id: StringName = &""
@export var encounter_position := Vector2.ZERO
@export var encounter_radius := 145.0
@export var encounter_actor_path: NodePath

func get_encounter_actor() -> Node2D:
	return get_node_or_null(encounter_actor_path) as Node2D if not encounter_actor_path.is_empty() else null

func encounter_world_position() -> Vector2:
	var actor := get_encounter_actor()
	return actor.global_position if actor != null else to_global(encounter_position)

func encounter_near(point: Vector2) -> bool:
	if encounter_id.is_empty() or (not encounter_actor_path.is_empty() and get_encounter_actor() == null):
		return false
	return encounter_world_position().distance_to(point) < encounter_radius

func exit_near(point: Vector2) -> WorldExit:
	var nearest: WorldExit
	var distance := INF
	for exit in exits:
		var candidate := to_global(exit.position).distance_to(point)
		if candidate < exit.radius and candidate < distance:
			nearest = exit
			distance = candidate
	return nearest

func update_occlusion(player_position: Vector2, delta: float) -> void:
	for path in canopy_paths:
		var canopy := get_node_or_null(path) as Sprite2D
		if canopy == null:
			continue
		var local := canopy.to_local(player_position - Vector2(0, 45))
		var behind: bool = player_position.y < canopy.get_parent().global_position.y and canopy.get_rect().has_point(local)
		canopy.modulate.a = move_toward(canopy.modulate.a, 0.38 if behind else 1.0, delta * 3.0)
