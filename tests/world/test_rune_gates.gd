extends SceneTree

var failed := false
var screen: Node
var game: Node
var world: ContinuousWorld
var arthur: CharacterBody2D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	expect(screen.play_game(), "START opens the gated production world")
	game = screen.get_node("Game").get_child(0)
	world = game.get_node("Exploration")
	arthur = world.get_node("Arthur")
	finish_dialogue()
	var grove_gate: RuneGate = world.get_node("GroveMazeGate")
	var field_gate: RuneGate = world.get_node("FieldGate")
	expect(grove_gate.scene_file_path == "res://scenes/world/rune_gate.tscn" and field_gate.scene_file_path == grove_gate.scene_file_path, "Scene connections own editable reusable gate instances")
	expect(grove_gate.is_locked() and grove_gate.required_encounter() == &"thrantis", "The grove-to-maze seal starts linked to Thrantis")
	expect(field_gate.is_locked() and field_gate.required_encounter() == &"scar" and not field_gate.get_state().return_armed, "The field entrance starts linked to Scar, not an unreachable Haze")
	expect(grove_gate.get_node("Energy").sprite_frames.get_frame_count(&"locked") == 4 and grove_gate.get_node("Energy").sprite_frames.get_animation_loop(&"locked"), "All four supplied rune frames loop while locked")
	expect(grove_gate.get_node("Frame").texture.resource_path == "res://assets/cavepave/rune_gates/gate_off.png", "The supplied inactive frame remains after unlocking")
	var forest: Vector2 = world.get_node("Forest/Arrival").global_position
	var maze: Vector2 = world.get_node("WheatMaze/Arrival").global_position
	var field: Vector2 = world.get_node("WheatField/Arrival").global_position
	expect(world.path_between(forest, maze).is_empty() and world.path_between(maze, field).is_empty(), "Closed seals block actual cross-scene navigation")
	for gate in [grove_gate, field_gate]:
		for side in [-1.0, 1.0]:
			await push_gate(gate, side, true)
			await push_gate(gate, side, false)
	check_no_bypass(grove_gate, 2000, 3400)
	check_no_bypass(field_gate, 2550, 3050)
	var clock: int = grove_gate.get_node("Energy").frame
	screen.open_menu()
	await frames(12)
	expect(grove_gate.get_node("Energy").frame == clock and grove_gate.is_locked(), "Menu freezes the closed gate animation without unlocking")
	screen.resume_game()
	await frames(3)
	await start_encounter(&"thrantis", false)
	expect(grove_gate.is_locked(), "Talking and starting combat do not open the seal")
	expect(game.return_from_battle(), "An unfinished encounter can still be left")
	finish_dialogue()
	expect(grove_gate.is_locked() and game.get_demo_state().completed_encounters.is_empty(), "Leaving early does not count as a finished fight")
	expect(not game.record_encounter_result(&"scar", &"") and not game.record_encounter_result(&"unknown", &"victory"), "Missing outcomes and unknown challengers cannot unlock seals")
	await start_encounter(&"thrantis", false)
	await finish_fight(&"victory")
	expect(not grove_gate.is_locked() and grove_gate.get_node("Barrier").collision_layer == 0, "A real victory unlocks Thrantis's seal before Return")
	expect(world.path_between(forest, maze).size() > 0, "Unlocking immediately refreshes cross-scene pathfinding")
	expect(game.retry_battle(), "The completed encounter remains replayable")
	expect(not grove_gate.is_locked(), "Retry never relocks a completed seal")
	game.return_from_battle()
	finish_dialogue()
	await frames(25)
	expect(not grove_gate.get_node("Energy").visible and grove_gate.get_node("Frame").visible, "Unlock dissolves the energy while preserving the inactive frame")
	await cross_open_gate(grove_gate, -1.0)
	await start_encounter(&"scar", true)
	await finish_fight(&"defeat")
	expect(not field_gate.is_locked() and not field_gate.get_state().return_armed, "A real defeat also opens Scar's forward seal")
	game.return_from_battle()
	finish_dialogue()
	await cross_open_gate(field_gate, -1.0)
	expect(field_gate.is_locked() and field_gate.required_encounter() == &"haze" and field_gate.get_state().return_armed, "After safe field entry, the same gate closes behind Arthur for Haze")
	expect(arthur.global_position.x > field_gate.global_position.x + 40, "Arming the return seal never closes on Arthur or pushes him through it")
	expect(world.path_between(field, maze).is_empty(), "Haze's active return seal blocks backtracking")
	await push_gate(field_gate, 1.0, true)
	await start_encounter(&"haze", true)
	await finish_fight(&"defeat")
	expect(not field_gate.is_locked() and game.get_demo_state().completed_encounters.size() == 3, "Finishing Haze's fight on defeat permanently opens the return route")
	game.return_from_battle()
	finish_dialogue()
	await cross_open_gate(field_gate, 1.0)
	expect(not field_gate.is_locked() and world.path_between(maze, field).size() > 0, "Completed forward and return routes stay open in both directions")
	screen.open_menu()
	screen.show_credits()
	screen.close_credits()
	screen.resume_game()
	expect(not grove_gate.is_locked() and not field_gate.is_locked(), "Menu, Credits and Resume preserve all completed seals")
	screen.queue_free()
	await process_frame
	var fresh = load("res://scenes/connected_demo.tscn").instantiate()
	root.add_child(fresh)
	expect(fresh.get_demo_state().completed_encounters.is_empty() and fresh.get_node("Exploration/GroveMazeGate").is_locked() and not fresh.get_node("Exploration/FieldGate").get_state().return_armed, "A new run has independent fresh progress, not modified shared scene resources")
	fresh.queue_free()
	await process_frame
	if not failed:
		print("PASS: Rune art, physical/no-hop/no-bypass seals, live navigation, actual victory and defeat unlocks, no early-leave award, safe Haze return arming, retries/menu persistence and fresh-run reset.")
	quit(1 if failed else 0)

func start_encounter(id: StringName, lose: bool) -> void:
	var paths := {&"thrantis": "Village/Thrantis", &"scar": "WheatMaze/Scar", &"haze": "WheatField/Haze"}
	var actor: Node2D = world.get_node(paths[id])
	var room: ExplorationRoom = actor.get_parent()
	var offset := Vector2(-75, 0) if id == &"haze" else Vector2(0, 75)
	game._set_zone(StringName(room.name.to_lower()), actor.global_position + offset)
	await frames(2)
	var arena = game.get_node("UI/Battle/Arena")
	var player = arena.get_node("Fighters/Arthur")
	player.stats = load("res://resources/combat/arthur_stats.tres").duplicate()
	if lose:
		player.stats.max_hp = 1
		var pattern: AttackPattern = load("res://resources/combat/scar_charge.tres").duplicate()
		pattern.warning_seconds = 0.05
		pattern.projectile_speed = 1000.0
		arena.patterns.assign([pattern])
	else:
		arena.patterns.clear()
	expect(game.interact(), "E opens the actual " + str(id) + " encounter")
	finish_dialogue()
	expect(game.get_demo_state().mode == &"battle", "Dialogue starts actual combat with " + str(id))
	if not lose:
		arena.get_node("Fighters/Scar").hp = 1

func finish_fight(outcome: StringName) -> void:
	if outcome == &"victory":
		press_key(KEY_L, true)
	for tick in range(150):
		await frames(1)
		if not game.get_demo_state().battle.outcome.is_empty():
			break
	press_key(KEY_L, false)
	expect(game.get_demo_state().battle.outcome == outcome, "The real arena resolves the expected " + str(outcome) + " outcome")

func push_gate(gate: RuneGate, side: float, jump: bool) -> void:
	var start := gate.global_position + Vector2(side * 40, -25)
	var room := world.room_at(start)
	game._set_zone(StringName(room.name.to_lower()), start)
	arthur.is_airborne = false
	arthur.jump_height = 0.0
	arthur.jump_velocity = 0.0
	await frames(2)
	if jump:
		arthur.start_jump()
	var action: StringName = &"move_right" if side < 0 else &"move_left"
	Input.action_press(action)
	Input.action_press(&"run")
	await frames(28)
	expect((arthur.global_position.x - gate.global_position.x) * side > 0, "Actual running%s cannot cross locked %s" % ["/hopping" if jump else "", gate.name])
	Input.action_release(action)
	Input.action_release(&"run")
	arthur.velocity = Vector2.ZERO
	await frames(2)

func cross_open_gate(gate: RuneGate, side: float) -> void:
	var start := gate.global_position + Vector2(side * 90, -25)
	var room := world.room_at(start)
	game._set_zone(StringName(room.name.to_lower()), start)
	arthur.is_airborne = false
	arthur.jump_height = 0.0
	arthur.jump_velocity = 0.0
	await frames(2)
	var destination: Vector2
	if gate.name == &"GroveMazeGate":
		destination = world.get_node("WheatMaze/Arrival" if side < 0 else "Forest/Arrival").global_position
	else:
		destination = world.get_node("WheatField/Arrival" if side < 0 else "WheatMaze/Arrival").global_position
	# Follow the real doorway's grid route; its wheat and stepped boundary are
	# intentionally not removed to permit an arbitrary straight-line test.
	var path := world.path_between(arthur.global_position, destination)
	expect(not path.is_empty(), "An open seal has a route to the next area's arrival")
	for point in path:
		for tick in range(100):
			var difference := point - arthur.global_position
			if difference.length() < 7:
				break
			var direction := difference.normalized() * minf(1.0, difference.length() / 24.0)
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			Input.action_press(&"run")
			var before := arthur.global_position
			await frames(1)
			expect(arthur.global_position.distance_to(before) <= 6.0, "Passing an open gate never teleports Arthur")
		if arthur.global_position.distance_to(point) > 15:
			expect(false, "Open gate path reaches waypoint %s, got %s" % [point, arthur.global_position])
			break
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	var crossed := (arthur.global_position.x - gate.global_position.x) * side < -40.0
	expect(crossed, "Actual movement crosses open %s (start %s, end %s, locked %s, body layer %d)" % [gate.name, start, arthur.global_position, gate.is_locked(), gate.get_node("Barrier").collision_layer])

func check_no_bypass(gate: RuneGate, from_y: int, to_y: int) -> void:
	for y in range(from_y + 10, to_y, 10):
		var floor_route := true
		for x in range(-75, 76, 10):
			if world.room_at(Vector2(gate.global_position.x + x, y)) == null:
				floor_route = false
				break
		if not floor_route:
			continue
		var transform := arthur.global_transform
		transform.origin = Vector2(gate.global_position.x - 75, y)
		expect(arthur.test_move(transform, Vector2(150, 0)), "The sealed scene connection has no walk-around gap at %s / y=%d" % [gate.name, y])

func finish_dialogue() -> void:
	for page in range(80):
		if game.get_demo_state().mode != &"dialogue":
			return
		game.advance_dialogue()

func press_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
