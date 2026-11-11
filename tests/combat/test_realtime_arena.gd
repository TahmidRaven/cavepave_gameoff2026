extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(1, 0)
	root.add_child(arena)
	await process_frame
	expect(arena.start(), "The production arena starts")
	Input.action_press(&"combat_right")
	await frames(50)
	Input.action_release(&"combat_right")
	expect(arena.get_state().arthur.x >= 5, "Arthur can cross the neutral board without shifting rows")
	expect(arena.get_state().facing == -1, "The right half faces left, independent of Scar's row")
	await frames(2)
	Input.action_press(&"combat_right")
	await frames(90)
	Input.action_release(&"combat_right")
	expect(arena.get_state().arthur == Vector2i(7, 0), "Movement stops at the edge; it never wraps")
	Input.action_press(&"combat_left")
	await frames(90)
	Input.action_release(&"combat_left")
	expect(arena.get_state().arthur == Vector2i(0, 0) and arena.get_state().facing == 1,
		"Crossing back to the left half restores right-facing spells")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.layout = arena.layout.duplicate()
	if "cracked_cells" in arena.layout:
		arena.layout.cracked_cells.assign([Vector2i(1, 2)])
		arena.layout.broken_cells.assign([Vector2i(3, 2)])
		arena.layout.repair_seconds = 1.0
	root.add_child(arena)
	await process_frame
	arena.start()
	Input.action_press(&"combat_right")
	await frames(15)
	Input.action_release(&"combat_right")
	var terrain: Dictionary = arena.get_state()
	expect(terrain.has("broken"), "The encounter exposes damaged terrain rather than tile ownership")
	if terrain.has("broken"):
		expect(terrain.arthur == Vector2i(2, 2) and terrain.broken.has(Vector2i(1, 2)),
			"Leaving a cracked tile breaks it; a pre-broken tile blocks the next step")
		Input.action_press(&"combat_left")
		await frames(15)
		Input.action_release(&"combat_left")
		expect(arena.get_state().arthur == Vector2i(2, 2), "Arthur cannot step back onto the broken tile")
		await frames(55)
		Input.action_press(&"combat_left")
		await frames(8)
		Input.action_release(&"combat_left")
		expect(arena.get_state().arthur.x < 2, "Broken terrain repairs on the authored world timer")
		arena.start()
		expect(arena.get_state().cracked.has(Vector2i(1, 2)) and arena.get_state().broken.has(Vector2i(3, 2)),
			"Retry restores the authored terrain, not the previous fight's damage")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Reference whole-board movement, edge blocking and half-facing.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
