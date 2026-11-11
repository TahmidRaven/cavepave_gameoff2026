extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var battle = load("res://scenes/combat/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	battle.start_coached_battle()
	await capture("01-lane-warning")
	var elapsed := 0.0
	var captured_columns := false
	var captured_shot := false
	var captured_shift := false
	Input.action_press(&"combat_fire")
	for frame in range(7200):
		var state: Dictionary = battle.get_state()
		# Desktop automation/capture can steal OS focus. This unattended driver
		# explicitly chooses Resume; suspension itself is tested by the flow suite.
		if state.suspended:
			for action in [&"combat_fire", &"move_up", &"move_down", &"shift_left"]:
				Input.action_release(action)
			battle.set_paused(false)
			Input.action_press(&"combat_fire")
		if not state.outcome.is_empty():
			break
		Input.action_release(&"shift_left")
		Input.action_release(&"move_up")
		Input.action_release(&"move_down")
		var hostile_shot := false
		for shot in state.projectiles:
			if shot.team == 1:
				hostile_shot = true
		if state.warning.kind == &"lane" and not state.warning.cells.is_empty():
			if state.warning.cells.has(state.arthur):
				Input.action_press(&"move_up" if state.arthur.y > 0 else &"move_down")
		elif not hostile_shot:
			if state.arthur.y > state.scar.y:
				Input.action_press(&"move_up")
			elif state.arthur.y < state.scar.y:
				Input.action_press(&"move_down")
		if state.warning.kind == &"columns" and not state.warning.cells.is_empty():
			if not captured_columns:
				await capture("02-column-warning")
				captured_columns = true
			if state.warning.cells.has(state.arthur) and state.shift_remaining <= 0:
				Input.action_press(&"shift_left")
				await physics_frame
				await physics_frame
				elapsed += 2.0 / Engine.physics_ticks_per_second
				if not captured_shift:
					await capture("03a-shifting-row")
					captured_shift = true
		if not captured_shot and not state.projectiles.is_empty():
			await capture("03-projectiles")
			captured_shot = true
		await physics_frame
		elapsed += 1.0 / Engine.physics_ticks_per_second
	Input.action_release(&"combat_fire")
	Input.action_release(&"shift_left")
	Input.action_release(&"move_up")
	Input.action_release(&"move_down")
	expect(battle.get_state().outcome == &"victory", "The complete production-stat Scar encounter is winnable through movement, fire, and Shift")
	expect(battle.get_state().arthur_hp > 0 and captured_columns, "Both independent Scar patterns occur before victory")
	print("Automated production-default fight duration: %.2fs; remaining HP: %d" % [elapsed, battle.get_state().arthur_hp])
	await capture("04-victory")
	expect(battle.retry_encounter(), "The victory menu can restart the fight")
	await capture("05-retry")
	for frame in range(7200):
		if battle.get_state().suspended:
			battle.set_paused(false)
		if battle.get_state().outcome == &"defeat":
			break
		await physics_frame
	expect(battle.get_state().outcome == &"defeat", "Ignoring warnings eventually reaches defeat with production stats")
	await capture("06-defeat")
	battle.queue_free()
	await process_frame
	if not failed:
		print("PASS: Full production-default realtime victory, retry, and defeat.")
	quit(1 if failed else 0)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
