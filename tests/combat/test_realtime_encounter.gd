extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(3, 2)
	root.add_child(arena)
	await process_frame
	arena.start()
	var initial: Dictionary = arena.get_state()
	expect(initial.warning.kind == &"scythe_sweep", "Scar opens with a telegraphed scythe arc, not another volley")
	expect(initial.split_territories and initial.warning.cells.size() == 6, "The opening sweep threatens the front two columns across three rows")
	var cells: Array = initial.warning.cells
	Input.action_press(&"combat_up")
	await frames(20)
	Input.action_release(&"combat_up")
	expect(arena.get_state().warning.cells == cells, "The announced spatial attack does not follow the player")
	await frames(95)
	expect(arena.get_state().scar != initial.scar, "Scar patrols independently while the locked attack sequence runs")
	arena.start()
	await frames(100)
	expect(arena.get_state().arthur_hp < initial.arthur_hp, "Staying at the front takes damage from the warned melee sweep")
	arena.start()
	Input.action_press(&"combat_shuffle")
	await frames(2)
	Input.action_release(&"combat_shuffle")
	var shuffling: Dictionary = arena.get_state()
	await frames(52)
	var during: Dictionary = arena.get_state()
	expect(during.chrono_remaining == 0 and during.deck.shuffle_remaining < shuffling.deck.shuffle_remaining,
		"The standard loadout reloads in real time without a free time-stop artifact")
	expect(during.scar != shuffling.scar and not during.fields.is_empty() and during.projectiles.is_empty(),
		"Scar moves and slashes during shuffle without disguising the attack as bullets")
	for frame in range(400):
		var state: Dictionary = arena.get_state()
		expect(state.scar.x >= 4, "Scar's independent patrol stays in enemy territory")
		for cell: Vector2i in state.warning.cells:
			expect(cell.x < 4, "All authored production warnings stay on Arthur's battlefield")
		await physics_frame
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
	await frames(30)
	expect(arena.get_state().scar == Vector2i(6, 2) and not arena.get_state().broken.has(Vector2i(6, 2)),
		"An announced volley does not move Scar or break his tile before the patrol interval")
	await frames(15)
	expect(arena.get_state().scar == Vector2i(6, 1) and arena.get_state().broken.has(Vector2i(6, 2)),
		"Independent enemy steps obey the same cracked-tile rules as Arthur")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Locked scythe attacks, independent territorial patrol and live shuffle pressure.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
