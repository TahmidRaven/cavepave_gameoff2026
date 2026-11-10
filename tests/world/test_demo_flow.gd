extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var path := "res://scenes/demo.tscn"
	if not ResourceLoader.exists(path):
		push_error("FAIL: The playable demonstration scene exists")
		quit(1)
		return
	var demo = load(path).instantiate()
	root.add_child(demo)
	await process_frame
	var initial: Dictionary = demo.get_demo_state()
	expect(initial.mode == &"dialogue" and initial.zone == &"village", "The village introduction starts in the dialogue system")
	expect(visible_control_hints(demo).size() == 1, "Exploration controls are shown once with the opening dialogue")
	for hint in visible_control_hints(demo):
		expect(Rect2(32, 730, 1216, 124).encloses(hint.get_global_rect()), "The controls belong inside the dialogue panel, not a separate HUD strip")
		expect(hint.get_theme_color("font_color") == Color.WHITE, "The dialogue's exploration control reminder is pure white")
	for text in demo.find_children("*", "RichTextLabel", true, false):
		if text.is_visible_in_tree():
			expect(text.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "Dialogue body paragraphs are center-aligned without adding text markup")
	expect(initial.has("music"), "The encounter exposes supplied music playback and mute state")
	if not initial.has("music"):
		demo.queue_free()
		quit(1)
		return
	expect(initial.music.track == "res://assets/audio/titlescreen.mp3" and initial.music.playing, "The introduction plays supplied title music")
	demo.set_music_muted(true)
	expect(demo.get_demo_state().music.muted, "Music can be muted without changing encounter state")
	demo.set_music_muted(false)
	expect(not demo.get_demo_state().music.muted, "Music can be restored")
	Input.action_press(&"move_right")
	for frame in range(20):
		await physics_frame
	Input.action_release(&"move_right")
	expect(demo.get_demo_state().arthur_position == initial.arthur_position, "Dialogue freezes exploration movement")
	demo.advance_dialogue()
	expect(demo.get_demo_state().mode == &"dialogue", "The first advance reveals a typing line without skipping dialogue")
	var revealed: String = demo.get_demo_state().dialogue_text
	for key in [KEY_ENTER, KEY_SPACE]:
		send_key(key, true)
		send_key(key, false)
		await process_frame
	expect(demo.get_demo_state().mode == &"dialogue" and demo.get_demo_state().dialogue_text == revealed, "Only E advances dialogue; Enter and Space do not")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	await capture("01-village-dialogue")
	# Exercise actual GUI touch routing with a real display, not the dummy backend.
	if DisplayServer.get_name() != "headless":
		tap_at(Vector2(20, 20))
		await process_frame
		await process_frame
		await capture("01a-touch-button")
		tap_at(Vector2(1130, 792))
		await process_frame
		expect(demo.get_demo_state().mode == &"dialogue" and demo.get_demo_state().dialogue_text != revealed, "The touch Continue button advances a revealed line once")
		if failed:
			demo.queue_free()
			await process_frame
			quit(1)
			return
		tap_at(Vector2(1130, 792))
		await process_frame
		expect(demo.get_demo_state().dialogue_text.begins_with("Walk to the right-hand trail"), "The touch button reveals the next typing line without skipping it")
		await capture("01b-touch-dialogue")
		tap_at(Vector2(1130, 792))
		await process_frame
		expect(demo.get_demo_state().mode == &"exploration", "A final Continue tap closes dialogue without reopening it")
	for step in range(12):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	expect(demo.get_demo_state().mode == &"exploration", "Completing dialogue safely returns to exploration")
	await process_frame
	expect(visible_scene_prompts(demo).is_empty(), "No Press E transition prompt appears away from an interaction")
	expect(visible_control_hints(demo).is_empty(), "Exploration has no persistent controls strip after the dialogue closes")
	expect(demo.get_demo_state().music.track == "res://assets/audio/predemo.mp3" and demo.get_demo_state().music.playing, "Exploration uses the supplied demo music")
	await capture("02-village")
	var before_keyboard: Vector2 = demo.get_demo_state().arthur_position
	send_key(KEY_D, true)
	for frame in range(12):
		await physics_frame
	send_key(KEY_D, false)
	await process_frame
	expect(demo.get_demo_state().arthur_position.x > before_keyboard.x, "A real keyboard event moves Arthur through the configured bindings")
	Engine.time_scale = 8.0
	await walk_right_until(demo, 1080.0)
	await process_frame
	expect(visible_scene_prompts(demo) == ["Press E to enter the forest."], "The village exit explicitly tells the player to press E")
	await capture("02a-forest-exit-prompt")
	expect(demo.interact() and demo.get_demo_state().zone == &"forest", "The village trail reaches the supplied forest scene")
	expect(visible_scene_prompts(demo) == ["Press E to return to the village."], "Changing zones refreshes its prompt immediately, without waiting for _process")
	await process_frame
	expect(visible_scene_prompts(demo) == ["Press E to return to the village."], "The forest entrance explicitly shows the return input")
	await capture("02b-village-return-prompt")
	expect(demo.interact() and demo.get_demo_state().zone == &"village", "The forest entrance still returns to the village")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var village_image := root.get_texture().get_image()
		expect(village_image.get_region(Rect2i(8, 640, 32, 32)).get_data() == village_image.get_region(Rect2i(8, 790, 32, 32)).get_data(), "Returning to the village restores its own continuous road")
	expect(demo.interact() and demo.get_demo_state().zone == &"forest", "Re-entering the forest selects its own floor again")
	await walk_right_until(demo, 500.0)
	await process_frame
	expect(visible_scene_prompts(demo).is_empty(), "The scene-change prompt disappears while walking between interaction points")
	await walk_right_until(demo, 860.0)
	await process_frame
	expect(visible_scene_prompts(demo) == ["Press E to talk to Scar."], "Scar's interaction explicitly shows Press E before dialogue and battle")
	var encounter_position: Vector2 = demo.get_demo_state().arthur_position
	await capture("03-forest")
	expect(visible_control_hints(demo).is_empty(), "Forest exploration does not bring the persistent controls strip back")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var forest_image := root.get_texture().get_image()
		expect(forest_image.get_region(Rect2i(8, 610, 32, 32)).get_data() == forest_image.get_region(Rect2i(8, 760, 32, 32)).get_data(), "Forest floor continues beneath dialogue without a village-road band")
	if not OS.get_cmdline_user_args().is_empty():
		Engine.time_scale = 1.0
	send_key(KEY_E, true)
	await process_frame
	send_key(KEY_E, false)
	expect(demo.get_demo_state().mode == &"dialogue", "Interacting with Scar opens pre-battle dialogue")
	expect(visible_scene_prompts(demo).is_empty(), "The exploration transition prompt is dismissed once dialogue opens")
	expect(visible_control_hints(demo).size() == 1, "The controls return with Scar's dialogue")
	if demo.get_demo_state().mode != &"dialogue":
		demo.queue_free()
		quit(1)
		return
	demo.advance_dialogue()
	await capture("03b-forest-dialogue")
	for step in range(12):
		if demo.get_demo_state().mode != &"dialogue":
			break
		if DisplayServer.get_name() == "headless":
			send_key(KEY_E, true)
			await process_frame
			send_key(KEY_E, false)
		else:
			tap_at(Vector2(1130, 792))
			await process_frame
	expect(demo.get_demo_state().mode == &"battle" and demo.get_demo_state().tutorial.active, "The first Scar fight starts with skippable inline coaching")
	expect(visible_control_hints(demo).is_empty(), "Exploration controls are hidden during battle")
	if demo.get_demo_state().mode != &"battle":
		demo.queue_free()
		await process_frame
		quit(1)
		return
	var practice_start: Dictionary = demo.get_demo_state().battle
	await capture("03c-coached-move")
	var early_attack: Dictionary = await demo.battle_command(&"attack")
	expect(not early_attack.accepted and demo.get_demo_state().battle == practice_start, "Coaching first asks for a safe step; an early attack spends nothing")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	expect((await demo.battle_command(&"move", {"cell": Vector2i(2, 1)})).accepted, "Coaching accepts the highlighted step out of the warning")
	expect(demo.get_demo_state().tutorial.step == &"attack", "Taking the safe step advances to the attack lesson")
	await capture("03d-coached-attack")
	var before_skip: Dictionary = demo.get_demo_state().battle
	if DisplayServer.get_name() == "headless":
		expect(await demo.skip_tutorial(), "Coaching can be skipped between lessons")
	else:
		click_at(Vector2(1130, 792))
		await process_frame
	expect(demo.get_demo_state().mode == &"battle" and not demo.get_demo_state().tutorial.active, "Skipping dismisses coaching without leaving the encounter")
	expect(demo.get_demo_state().battle == before_skip, "Skipping preserves all actual encounter progress")
	expect(demo.get_demo_state().battle.round == 1 and demo.get_demo_state().battle.scar_hp == 8, "The dialogue-completion key does not also issue a battle action")
	if demo.get_demo_state().mode != &"battle":
		demo.queue_free()
		quit(1)
		return
	await capture("04-battle")
	send_key(KEY_2, true)
	send_key(KEY_2, false)
	await process_frame
	for button in demo.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text == "<  Left":
			click_at(button.get_global_rect().get_center())
	await process_frame
	await capture("04b-shift-preview")
	send_key(KEY_ESCAPE, true)
	send_key(KEY_ESCAPE, false)
	await process_frame
	expect(demo.get_demo_state().battle.round == 1, "Previewing and cancelling Shift spends no action")
	Input.action_press(&"move_right")
	for frame in range(10):
		await physics_frame
	Input.action_release(&"move_right")
	expect(demo.get_demo_state().arthur_position == encounter_position, "Battle keeps exploration movement frozen")
	expect(demo.retry_battle() and demo.get_demo_state().battle == practice_start, "Retry restores the fight and does not force skipped coaching again")
	for turn in range(3):
		await demo.battle_command(&"wait")
	expect(demo.get_demo_state().battle.outcome == &"defeat", "The actual battle scene reaches defeat")
	await capture("05-defeat")
	expect(demo.retry_battle(), "The encounter can be retried without re-entering the world")
	expect(demo.get_demo_state().battle.arthur_hp == 6 and demo.get_demo_state().battle.round == 1, "Scene retry clears the previous encounter")
	expect(demo.return_from_battle(), "Battle has a safe return control")
	expect(visible_control_hints(demo).size() == 1, "Returning from battle shows the controls with aftermath dialogue")
	for step in range(12):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	expect(demo.get_demo_state().mode == &"exploration" and demo.get_demo_state().zone == &"forest", "Aftermath dialogue returns to the same exploration zone")
	expect(visible_control_hints(demo).is_empty(), "Aftermath completion hides the controls again")
	expect(demo.get_demo_state().arthur_position == encounter_position, "Returning preserves Arthur's exploration position")
	expect(demo.interact(), "A fresh interaction can replay the encounter")
	for step in range(12):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	expect(demo.get_demo_state().battle.scar_hp == 8, "Replay starts with an undamaged Scar")
	var winning_route: Array = [
		[&"move", {"cell": Vector2i(2, 1)}], [&"attack", {}],
		[&"shift", {"row": 1, "direction": -1}],
		[&"move", {"cell": Vector2i(0, 1)}], [&"attack", {}],
		[&"shift", {"row": 1, "direction": -1}],
		[&"move", {"cell": Vector2i(4, 1)}], [&"attack", {}],
		[&"shift", {"row": 1, "direction": -1}],
		[&"attack", {}],
	]
	for step in winning_route:
		if step[0] == &"shift":
			capture_after(0.23, "motion-shift-round-%d" % demo.get_demo_state().battle.round)
		elif step[0] == &"attack":
			capture_after(0.64, "motion-attack-round-%d" % demo.get_demo_state().battle.round)
		var result: Dictionary = await demo.battle_command(step[0], step[1])
		expect(result.accepted, "The real scene presents each step of the winning route")
		if step[0] == &"shift":
			await capture("06-shift-round-%d" % demo.get_demo_state().battle.round)
	expect(demo.get_demo_state().battle.outcome == &"victory", "The real scene reaches victory after four hits")
	await capture("07-victory")
	expect(demo.return_from_battle(), "Victory can return to the forest")
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "Scar is disabled. Shifting the battlefield changed the outcome.", "The victory dialogue uses Shifting the battlefield")
	await capture("08-victory-dialogue")
	for step in range(12):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	expect(demo.get_demo_state().mode == &"exploration", "Victory aftermath completes normally")
	if not failed:
		print("PASS: Village, forest, dialogue, battle, defeat, retry, replay, victory, return, and input gating.")
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	quit(1 if failed else 0)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	var directory := arguments[0]
	DirAccess.make_dir_recursive_absolute(directory)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(directory.path_join(label + ".png"))

func capture_after(seconds: float, label: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await create_timer(seconds).timeout
	await capture(label)

func send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func visible_control_hints(demo) -> Array[Label]:
	var hints: Array[Label] = []
	for label in demo.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("WASD"):
			hints.append(label)
	return hints

func visible_scene_prompts(demo) -> Array[String]:
	var prompts: Array[String] = []
	for label in demo.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("Press E"):
			prompts.append(label.text)
	return prompts

func click_at(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func tap_at(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.index = 0
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func walk_right_until(demo, target: float) -> void:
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
