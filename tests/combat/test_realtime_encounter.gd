extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.start()
	var warning: Dictionary = arena.get_state().warning
	expect(warning.cells.size() == 8 and warning.cells.has(Vector2i(1, 2)),
		"Scar announces a full lane before launching a projectile")
	Input.action_press(&"move_up")
	await frames(20)
	Input.action_release(&"move_up")
	expect(arena.get_state().warning.cells == warning.cells,
		"The announced lane does not chase Arthur during windup")
	await frames(68)
	expect(arena.get_state().arthur_hp == 20, "Leaving the announced lane dodges Scar's travelling shot")
	await frames(40)
	expect(arena.get_state().warning.kind == &"columns", "Scar independently alternates to his column blast")
	var columns: Array = arena.get_state().warning.cells
	Input.action_press(&"shift_left")
	await frames(2)
	Input.action_release(&"shift_left")
	expect(arena.get_state().warning.cells == columns and not columns.has(arena.get_state().arthur),
		"One correctly directed Shift leaves the fixed two-column warning")
	await frames(55)
	expect(arena.get_state().arthur_hp == 20, "The column blast resolves only against its announced cells")
	arena.start()
	await frames(100)
	expect(arena.get_state().arthur_hp == 18, "Ignoring a lane warning deals the authored two damage once")
	var lane = load("res://resources/combat/scar_lane.tres").duplicate()
	lane.warning_seconds = 0.05
	lane.recovery_seconds = 0.05
	lane.projectile_speed = 1000.0
	arena.patterns.assign([lane])
	arena.start()
	await frames(20)
	expect(arena.get_state().arthur_hp == 18, "Post-hit protection prevents a rapid burst from draining HP repeatedly")
	var blast = load("res://resources/combat/scar_columns.tres")
	arena.patterns.assign([blast])
	arena.start()
	Input.action_press(&"shift_right")
	await frames(2)
	Input.action_release(&"shift_right")
	await frames(55)
	expect(arena.get_state().arthur_hp == 18, "Shifting within the threatened columns grants no invulnerability")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Scar locked warnings, independent patterns, dodging, and damage.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
