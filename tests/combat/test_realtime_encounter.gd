extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.start()
	var initial: Dictionary = arena.get_state()
	expect(initial.warning.kind == &"column_charge", "Scar opens with a full-column moving charge, not yesterday's lane shot")
	var cells: Array = initial.warning.cells
	Input.action_press(&"combat_up")
	await frames(20)
	Input.action_release(&"combat_up")
	expect(arena.get_state().warning.cells == cells, "The announced spatial attack does not follow the player")
	await frames(95)
	expect(arena.get_state().scar.x != initial.scar.x, "Scar moves independently while carrying a damaging column across the board")
	expect(arena.get_state().arthur_hp < initial.arthur_hp, "Standing in the charge path takes damage, even on a different row")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/combat/arena.tscn").instantiate()
	var rain = load("res://resources/combat/scar_rain.tres").duplicate()
	arena.patterns.assign([rain])
	root.add_child(arena)
	await process_frame
	arena.start()
	initial = arena.get_state()
	expect(initial.warning.kind == &"cross_rain" and initial.warning.cells.size() == 3,
		"Cross rain first announces three separate landing tiles")
	await frames(46)
	var split: Dictionary = arena.get_state()
	expect(split.warning.cells.size() > 3 and split.warning.cells != initial.warning.cells,
		"The rain splits outward into cardinal neighbors instead of retargeting Arthur")
	expect(split.cracked.has(Vector2i(1, 2)) and split.arthur_hp == initial.arthur_hp - rain.damage,
		"Rain impacts damage the occupant and crack terrain")
	rain.cracks_tiles = false
	arena.start()
	await frames(46)
	expect(arena.get_state().cracked.is_empty(), "An authored rain variant can disable terrain damage without code changes")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.assign([load("res://resources/combat/scar_charge.tres")])
	arena.layout = arena.layout.duplicate()
	arena.layout.cracked_cells.assign([Vector2i(6, 2)])
	root.add_child(arena)
	await process_frame
	arena.start()
	await frames(45)
	expect(arena.get_state().scar == Vector2i(6, 2) and not arena.get_state().broken.has(Vector2i(6, 2)),
		"Announcing/resolving the charge's starting column does not break Scar's tile before he leaves")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Locked spatial warnings and independently moving column charge.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
