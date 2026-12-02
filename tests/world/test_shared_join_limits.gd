extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := load("res://scenes/world/connected_world.tscn") as PackedScene
	var world := scene.instantiate() as ContinuousWorld
	var ground_before := {}
	var limits_before := {}
	for room in world.get_children():
		if not room is ExplorationRoom:
			continue
		ground_before[room.name] = cells(room.get_node("Ground"))
		var limits := room.get_node_or_null("Limits") as TileMapLayer
		if limits != null:
			limits_before[room.name] = cells(limits)
	root.add_child(world)
	var removed := 0
	for room in world.get_children():
		if not room is ExplorationRoom:
			continue
		var ground: TileMapLayer = room.get_node("Ground")
		var after := cells(ground)
		expect(after.size() == ground_before[room.name].size(), "No ground tiles are added or removed in " + str(room.name))
		for cell in ground_before[room.name]:
			var before: Array = ground_before[room.name][cell]
			var current: Array = after.get(cell, [])
			# Existing doorway bevels may change only a collision alternative.
			expect(current.size() == 3 and current[0] == before[0] and current[1] == before[1], "Ground source/art coordinates remain authored")
		var limits := room.get_node_or_null("Limits") as TileMapLayer
		if limits == null:
			continue
		for cell in limits_before[room.name]:
			var before: Array = limits_before[room.name][cell]
			if limits.get_cell_source_id(cell) != -1:
				expect(cells_at(limits, cell) == before, "Retained boundary tiles are unchanged")
				continue
			removed += 1
			var world_cell := world._cell(limits.to_global(limits.map_to_local(cell)))
			expect(before[0] == 0 and before[1] == Vector2i(6, 4), "Only invisible black boundary tiles may be cleared")
			expect(world._floor.has(world_cell) and world._floor[world_cell] != room, "Cleared boundary overlaps a neighbour's walkable floor")
			var adjacent := false
			for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				adjacent = adjacent or world._floor.get(world_cell + direction) == room
			expect(adjacent, "Cleared boundary directly adjoins its owner's walkable floor")
	expect(removed > 0, "Regression exercises stale invisible shared boundaries")
	var maze: TileMapLayer = world.get_node("WheatMaze/Limits")
	for cell in [Vector2i(24, 19), Vector2i(24, 20)]:
		expect(limits_before[&"WheatMaze"].has(cell) and maze.get_cell_source_id(cell) == -1, "Field doorway's stale boundary is cleared at " + str(cell))
	var pristine := scene.instantiate()
	for name in ground_before:
		expect(cells(pristine.get_node(str(name) + "/Ground")) == ground_before[name], "Shared scene Ground resources stay unchanged")
	for name in limits_before:
		expect(cells(pristine.get_node(str(name) + "/Limits")) == limits_before[name], "Shared scene Limits resources stay unchanged")
	pristine.free()
	world.queue_free()
	await process_frame
	if not failed:
		print("PASS: Stale invisible join boundaries cleared only over adjacent-room floor; authored terrain/art, ordinary walls and shared scene resources preserved. Cells cleared: ", removed)
	quit(1 if failed else 0)

func cells(layer: TileMapLayer) -> Dictionary:
	var result := {}
	for cell in layer.get_used_cells():
		result[cell] = cells_at(layer, cell)
	return result

func cells_at(layer: TileMapLayer, cell: Vector2i) -> Array:
	return [layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell)]

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
