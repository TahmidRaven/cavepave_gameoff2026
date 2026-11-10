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
	finish_dialogue(demo)
	Engine.time_scale = 8.0
	await walk_right(demo, 1080.0)
	expect(demo.interact(), "The tutorial route enters the forest")
	await walk_right(demo, 860.0)
	expect(demo.interact(), "Scar still starts the original pre-battle conversation")
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "Scar's cannon is waking up. The marked columns show where the next shot will land.", "The original Scar dialogue is preserved")
	finish_dialogue(demo)
	expect(demo.get_demo_state().mode == &"tutorial", "Practice precedes the first real encounter")
	if not OS.get_cmdline_user_args().is_empty():
		Engine.time_scale = 1.0
	await capture("tutorial-01-step")
	var fresh_battle: Dictionary = demo.get_demo_state().battle
	await demo.battle_command(&"move", {"cell": Vector2i(2, 1)})
	await capture("tutorial-02-attack")
	expect(demo.retry_battle(), "Retry during practice restarts the lessons rather than bypassing them")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	expect(demo.get_demo_state().tutorial.step == &"move" and demo.get_demo_state().battle == fresh_battle, "Practice retry restores the first lesson and starting board")
	await demo.battle_command(&"move", {"cell": Vector2i(2, 1)})
	expect((await demo.battle_command(&"attack")).accepted, "The second lesson accepts a same-row shot")
	expect(demo.get_demo_state().tutorial.step == &"move_for_shift", "The shot advances to the wide-barrage lesson")
	expect(demo.get_demo_state().battle.arthur_hp == 6 and demo.get_demo_state().battle.scar_hp == 6, "Stepping out first avoids retaliation while teaching actual damage")
	expect(demo.get_demo_state().battle.warning_columns == [1, 2, 3], "Practice uses the real fixed wide-barrage warning")
	await capture("tutorial-03-barrage-step")
	expect((await demo.battle_command(&"move", {"cell": Vector2i(1, 1)})).accepted, "The barrage lesson accepts one preparatory step")
	await capture("tutorial-04-shift")
	var before_shift: Dictionary = demo.get_demo_state().battle
	expect(not (await demo.battle_command(&"shift", {"row": 0, "direction": -1})).accepted and demo.get_demo_state().battle == before_shift, "A different row cannot accidentally spend the tutorial action")
	expect((await demo.battle_command(&"shift", {"row": 1, "direction": -1})).accepted, "The practice row Shift carries Arthur beyond the locked barrage")
	expect(demo.get_demo_state().tutorial.step == &"complete" and demo.get_demo_state().mode == &"tutorial", "The completed lesson waits for Start fight instead of surprising the player")
	expect(demo.get_demo_state().battle.arthur_cell == Vector2i(0, 1) and demo.get_demo_state().battle.arthur_hp == 6, "The taught movement plus Shift avoids the actual barrage")
	await capture("tutorial-05-complete")
	var completed: Dictionary = demo.get_demo_state().battle
	expect(not (await demo.battle_command(&"attack")).accepted and demo.get_demo_state().battle == completed, "Practice accepts no stray commands after the lessons are complete")
	var start := InputEventKey.new()
	start.physical_keycode = KEY_E
	start.pressed = true
	Input.parse_input_event(start)
	Input.flush_buffered_events()
	await process_frame
	start.pressed = false
	Input.parse_input_event(start)
	Input.flush_buffered_events()
	expect(demo.get_demo_state().mode == &"battle" and demo.get_demo_state().battle == fresh_battle, "E starts a completely fresh Scar fight, clearing practice damage and shifts")
	await capture("tutorial-06-fresh-fight")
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
	expect(skipped.return_from_battle(), "A player may leave practice and return later")
	finish_dialogue(skipped)
	expect(skipped.get_demo_state().mode == &"exploration" and not skipped.get_demo_state().tutorial.active, "Leaving practice clears active tutorial guidance")
	skipped.interact()
	finish_dialogue(skipped)
	expect(skipped.get_demo_state().mode == &"tutorial" and skipped.get_demo_state().tutorial.step == &"move", "An abandoned tutorial restarts cleanly on the next interaction")
	var skip_start: Dictionary = skipped.get_demo_state().battle
	var world_position: Vector2 = skipped.get_demo_state().arthur_position
	Input.action_press(&"move_right")
	for frame in range(5):
		await physics_frame
	Input.action_release(&"move_right")
	expect(skipped.get_demo_state().arthur_position == world_position, "Practice freezes exploration just like the real fight")
	skipped.battle_command(&"move", {"cell": Vector2i(2, 1)})
	expect(await skipped.skip_tutorial(), "Skip during a practice animation waits safely and still enters the fight")
	await create_timer(0.3).timeout
	expect(skipped.get_demo_state().mode == &"battle" and skipped.get_demo_state().battle == skip_start, "A late practice animation cannot overwrite the fresh real fight")
	skipped.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Original dialogue, guided practice, safe skip/completion, reset, and input gating.")
	quit(1 if failed else 0)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))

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
