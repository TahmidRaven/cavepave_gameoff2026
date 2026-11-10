extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "A quiet village. A restless forest. Something is guarding the path ahead.", "The original opening dialogue is preserved")
	demo.advance_dialogue()
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "Walk to the right-hand trail and face your opponent . press E", "The village Field notes use the user's reviewed D2 wording")
	await capture("tutorial-00-trail-notes")
	finish_dialogue(demo)
	Engine.time_scale = 8.0
	await walk_right(demo, 1080.0)
	expect(demo.interact(), "The tutorial route enters the forest")
	await walk_right(demo, 860.0)
	expect(demo.interact(), "Scar still starts the original pre-battle conversation")
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "Scar's cannon is waking up. The marked columns show where the next shot will land.", "The original Scar dialogue is preserved")
	demo.advance_dialogue()
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "Take one step, then Attack, Shift, or Wait.\nShift carries tiles & fighters, but never moves the attack warning.", "The pre-battle Field notes preserve the user's D4 wording and line break")
	await capture("tutorial-00-battle-notes")
	finish_dialogue(demo)
	expect(demo.get_demo_state().mode == &"battle" and demo.get_demo_state().tutorial.active, "Coaching begins inside the real Scar encounter, not a separate practice fight")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	if not OS.get_cmdline_user_args().is_empty():
		Engine.time_scale = 1.0
	await capture("tutorial-01-step")
	var fresh_battle: Dictionary = demo.get_demo_state().battle
	await demo.battle_command(&"move", {"cell": Vector2i(2, 1)})
	await capture("tutorial-02-attack")
	expect(demo.retry_battle(), "Retry during coaching restarts the encounter and lessons")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	expect(demo.get_demo_state().tutorial.step == &"move" and demo.get_demo_state().battle == fresh_battle, "A coached retry restores the first lesson and starting board")
	await demo.battle_command(&"move", {"cell": Vector2i(2, 1)})
	send_key(KEY_1)
	await process_frame
	expect(demo.get_demo_state().action_preview.label == "Safe" and demo.get_demo_state().battle.scar_hp == 8, "The attack lesson teaches its real consequence before confirmation")
	await capture("tutorial-03-confirm-attack")
	send_key(KEY_ENTER)
	await demo.battle_action_finished
	expect(demo.get_demo_state().tutorial.step == &"shift", "The shot teaches Shift directly, without another movement combination")
	expect(demo.get_demo_state().battle.arthur_hp == 6 and demo.get_demo_state().battle.scar_hp == 6, "Stepping out first avoids retaliation while teaching actual damage")
	expect(demo.get_demo_state().battle.warning_columns == [2, 3], "The first encounter threatens two adjacent columns")
	await capture("tutorial-04-shift")
	var before_shift: Dictionary = demo.get_demo_state().battle
	expect(not (await demo.battle_command(&"shift", {"row": 0, "direction": -1})).accepted and demo.get_demo_state().battle == before_shift, "A different row cannot accidentally spend the tutorial action")
	if DisplayServer.get_name() == "headless":
		expect((await demo.battle_command(&"shift", {"row": 1, "direction": -1})).accepted, "One coached Shift escapes the barrage")
	else:
		send_key(KEY_2)
		await process_frame
		for button in demo.find_children("*", "Button", true, false):
			if button.is_visible_in_tree() and button.text == "<  Left":
				click_at(button.get_global_rect().get_center())
		await process_frame
		expect(demo.get_demo_state().action_preview.label == "Safe", "The live Shift lesson previews Safe without a preparatory move")
		await capture("tutorial-04-confirm-shift")
		await create_timer(1.0).timeout
		await capture("tutorial-04-slide-preview")
		send_key(KEY_ENTER)
		await demo.battle_action_finished
	expect(not demo.get_demo_state().tutorial.active and demo.get_demo_state().mode == &"battle", "Completing coaching continues the same real encounter")
	expect(demo.get_demo_state().battle.arthur_cell == Vector2i(1, 1) and demo.get_demo_state().battle.arthur_hp == 6, "One Shift alone avoids the actual barrage")
	expect(demo.get_demo_state().battle.scar_hp == 6 and demo.get_demo_state().battle.round == 3, "The attack damage and elapsed rounds remain real after coaching ends")
	await capture("tutorial-05-complete")
	await demo.battle_command(&"move", {"cell": Vector2i(0, 1)})
	expect((await demo.battle_command(&"attack")).accepted and demo.get_demo_state().battle.scar_hp == 4, "Normal combat continues without restarting or leaving coaching")
	for step in [[&"shift", {"row": 1, "direction": -1}], [&"move", {"cell": Vector2i(4, 1)}], [&"attack", {}], [&"shift", {"row": 1, "direction": -1}], [&"attack", {}]]:
		expect((await demo.battle_command(step[0], step[1])).accepted, "The encounter can be completed using single-Shift escapes")
	expect(demo.get_demo_state().battle.outcome == &"victory" and demo.get_demo_state().battle.arthur_hp == 6, "The actual coached encounter is winnable without Move plus Shift combinations")
	demo.queue_free()
	await process_frame
	var skipped = load("res://scenes/demo.tscn").instantiate()
	Engine.time_scale = 8.0
	root.add_child(skipped)
	await process_frame
	finish_dialogue(skipped)
	await walk_right(skipped, 1080.0)
	skipped.interact()
	await walk_right(skipped, 860.0)
	skipped.interact()
	finish_dialogue(skipped)
	expect(skipped.return_from_battle(), "A player may leave the coached encounter and return later")
	finish_dialogue(skipped)
	expect(skipped.get_demo_state().mode == &"exploration" and not skipped.get_demo_state().tutorial.active, "Leaving the encounter clears active coaching")
	skipped.interact()
	finish_dialogue(skipped)
	expect(skipped.get_demo_state().mode == &"battle" and skipped.get_demo_state().tutorial.step == &"move", "An abandoned coaching session restarts inside the next encounter")
	var skip_start: Dictionary = skipped.get_demo_state().battle
	var world_position: Vector2 = skipped.get_demo_state().arthur_position
	Input.action_press(&"move_right")
	for frame in range(5):
		await physics_frame
	Input.action_release(&"move_right")
	expect(skipped.get_demo_state().arthur_position == world_position, "The coached encounter freezes exploration movement")
	skipped.battle_command(&"move", {"cell": Vector2i(2, 1)})
	expect(await skipped.skip_tutorial(), "Skip during a coached animation waits safely and continues the fight")
	await create_timer(0.3).timeout
	expect(skipped.get_demo_state().mode == &"battle" and skipped.get_demo_state().battle.arthur_cell == Vector2i(2, 1) and not skipped.get_demo_state().battle.can_move, "Skipping coaching preserves the actual move instead of resetting the fight")
	expect(skipped.get_demo_state().battle.scar_hp == skip_start.scar_hp and not skipped.get_demo_state().tutorial.active, "Skipping dismisses guidance, not the encounter")
	skipped.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Inline coaching, actual fight progress, single-Shift escapes, skip/retry, and victory.")
	quit(1 if failed else 0)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))

func send_key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func click_at(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func finish_dialogue(demo) -> void:
	for step in range(12):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()

func walk_right(demo, target: float) -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"run")
	for frame in range(160):
		if demo.get_demo_state().arthur_position.x >= target:
			break
		await physics_frame
	Input.action_release(&"move_right")
	Input.action_release(&"run")
	for frame in range(3):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
