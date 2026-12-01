extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var bindings := {
		&"combat_left": [KEY_A, KEY_LEFT], &"combat_right": [KEY_D, KEY_RIGHT],
		&"combat_up": [KEY_W, KEY_UP], &"combat_down": [KEY_S, KEY_DOWN],
		&"cast_left": [KEY_J], &"cast_right": [KEY_K], &"combat_fire": [KEY_L],
		&"combat_shuffle": [KEY_SPACE, KEY_R], &"combat_pause": [KEY_ESCAPE],
	}
	for action in bindings:
		var keys := []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys.append(event.physical_keycode)
		expect(keys == bindings[action], "The authored physical combat keys match " + str(action))
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(1, 0)
	root.add_child(arena)
	await process_frame
	expect(arena.start(), "The production arena starts")
	Input.action_press(&"combat_right")
	await frames(50)
	Input.action_release(&"combat_right")
	expect(arena.get_state().arthur == Vector2i(3, 0), "Arthur can use all four allied columns but cannot enter enemy territory")
	expect(arena.get_state().facing == 1, "Arthur faces forward toward Scar's territory, independent of Scar's row")
	await frames(2)
	Input.action_press(&"combat_right")
	await frames(90)
	Input.action_release(&"combat_right")
	expect(arena.get_state().arthur == Vector2i(3, 0), "Holding into the territory boundary neither crosses nor wraps")
	Input.action_press(&"combat_left")
	await frames(90)
	Input.action_release(&"combat_left")
	expect(arena.get_state().arthur == Vector2i(0, 0) and arena.get_state().facing == 1,
		"The allied outside edge also blocks movement without reversing aim")
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(1, 2)
	arena.start()
	Input.action_press(&"combat_right")
	await frames(2)
	Input.action_press(&"combat_up")
	await frames(2)
	expect(arena.get_state().arthur == Vector2i(2, 1), "A fresh perpendicular press immediately interrupts held movement, without waiting for repeat cooldown")
	Input.action_release(&"combat_up")
	await frames(2)
	expect(arena.get_state().arthur == Vector2i(3, 1), "Releasing the newer direction returns control to the still-held direction")
	Input.action_release(&"combat_right")
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(1, 1)
	arena.start()
	await tap_key(KEY_W)
	expect(arena.get_state().arthur == Vector2i(1, 0) and arena.get_state().deck.casts == 0,
		"Physical W moves upward without casting the right spell")
	await tap_key(KEY_D)
	expect(arena.get_state().arthur == Vector2i(2, 0), "Physical D moves right")
	await tap_key(KEY_S)
	expect(arena.get_state().arthur == Vector2i(2, 1), "Physical S moves down")
	await tap_key(KEY_A)
	expect(arena.get_state().arthur == Vector2i(1, 1), "Physical A moves left")
	var left_spell: StringName = arena.get_state().deck.hand[0].id
	await tap_key(KEY_J)
	expect(arena.get_state().deck.cast_counts.get(left_spell, 0) == 1, "Physical J casts the actual left-hand card")
	var right_spell: StringName = arena.get_state().deck.hand[1].id
	await tap_key(KEY_K)
	expect(arena.get_state().deck.cast_counts.get(right_spell, 0) == 1, "Physical K casts the actual right-hand card")
	expect(arena.get_state().deck.casts == 2 and arena.get_state().arthur == Vector2i(1, 1),
		"Physical J and K cast the two loaded spells without moving Arthur")
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(1, 2)
	arena.start()
	for retired in [KEY_X, KEY_Q, KEY_C]:
		await tap_key(retired)
	expect(arena.get_state().projectiles.is_empty() and arena.get_state().scar_hp == 800 and arena.get_state().deck.casts == 0 and arena.get_state().deck.shuffles == 0,
		"Retired Q/C/X bindings do not cast, fire or shuffle")
	await tap_key(KEY_L, 30)
	expect(arena.get_state().scar_hp < 800 and arena.get_state().deck.shuffles == 0 and arena.get_state().deck.casts == 0,
		"Holding physical L fires repeatedly without shuffling or casting")
	arena.start()
	await tap_key(KEY_SPACE, 180)
	expect(arena.get_state().deck.shuffles == 1 and arena.get_state().weapon_shots == 0 and arena.get_state().deck.casts == 0,
		"Physical Space shuffles exactly once even when held past reload, without firing or casting")
	arena.start()
	await tap_key(KEY_R)
	expect(arena.get_state().deck.shuffles == 1 and arena.get_state().projectiles.is_empty(),
		"Physical R manually shuffles without firing the weapon")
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
		print("PASS: Split territories, physical WASD/J/K/L and Space/R, retired keys, responsive cardinal input, fixed forward aim and terrain.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func tap_key(key: Key, held_frames := 3) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(held_frames)
	event = InputEventKey.new()
	event.physical_keycode = key
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(8)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
