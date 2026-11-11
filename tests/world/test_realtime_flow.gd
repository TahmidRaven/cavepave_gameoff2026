extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	expect(demo.get_demo_state().mode == &"dialogue", "The prototype still opens with village dialogue")
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "I'm Ker, I'm rare\nI care for the village", "Today's supplied Ker introduction replaces the old prototype opening")
	finish_dialogue(demo)
	await walk_right(demo, 1080.0)
	expect(demo.interact() and demo.get_demo_state().zone == &"forest", "The village trail enters the forest")
	await walk_right(demo, 860.0)
	var world_position: Vector2 = demo.get_demo_state().arthur_position
	expect(demo.interact(), "Scar opens the pre-battle conversation")
	send_key(KEY_E, true)
	finish_dialogue(demo)
	await frames(2)
	send_key(KEY_E, false)
	var state: Dictionary = demo.get_demo_state()
	expect(state.battle.columns == 8 and state.battle.arthur_hp == 200 and state.tutorial.active,
		"The actual Scar interaction starts the realtime arena with nonblocking coaching")
	expect(not demo.get_node("UI/MusicButton").is_visible_in_tree(), "The exploration music button cannot overlap Scar's combat HP")
	expect(state.battle.arthur == Vector2i(1, 2) and state.battle.projectiles.is_empty() and state.battle.deck.casts == 0,
		"The held dialogue E key does not fire into the fresh encounter")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	await capture("01-realtime-entry")
	# Physical X exercises the weapon mapping independently of dialogue E.
	await frames(2)
	send_key(KEY_X, true)
	await frames(30)
	send_key(KEY_X, false)
	expect(demo.get_demo_state().battle.scar_hp < state.battle.scar_hp, "Physical fire works during coaching without waiting for a lesson")
	expect(demo.get_demo_state().arthur_position == world_position, "Exploration remains frozen during the realtime fight")
	var progress: Dictionary = demo.get_demo_state().battle
	expect(demo.skip_tutorial(), "Coaching is skippable while combat is running")
	expect(demo.get_demo_state().battle == progress and not demo.get_demo_state().tutorial.active, "Skipping guidance does not reset or pause combat")
	send_key(KEY_ESCAPE, true)
	send_key(KEY_ESCAPE, false)
	await process_frame
	var paused: Dictionary = demo.get_demo_state().battle
	expect(paused.suspended, "Escape opens a real pause menu")
	await frames(70)
	expect(demo.get_demo_state().battle == paused, "The pause menu freezes every combat clock")
	await capture("02-paused")
	send_key(KEY_ESCAPE, true)
	send_key(KEY_ESCAPE, false)
	await process_frame
	expect(not demo.get_demo_state().battle.suspended, "Escape resumes without consuming an action")
	root.focus_exited.emit()
	expect(demo.get_demo_state().battle.suspended,
		"The native window-focus signal pauses combat; DOM blur is verified separately in the browser")
	demo.get_node("UI/Battle").set_paused(false)
	demo.get_node("UI/Battle/FocusGuard").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var backgrounded: Dictionary = demo.get_demo_state().battle
	await frames(60)
	expect(backgrounded.suspended and demo.get_demo_state().battle == backgrounded,
		"The engine's focus-loss notification freezes combat")
	demo.get_node("UI/Battle/FocusGuard").notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	expect(demo.get_demo_state().battle.suspended, "Returning focus requires an explicit Resume")
	send_key(KEY_ESCAPE, true)
	send_key(KEY_ESCAPE, false)
	await process_frame
	expect(demo.retry_battle(), "Retry is available in the actual encounter")
	expect(demo.get_demo_state().battle.arthur == Vector2i(1, 2) and demo.get_demo_state().battle.scar_hp == 800 and demo.get_demo_state().battle.deck.casts == 0, "Retry restores spawn, HP and the spell deck")
	expect(demo.return_from_battle(), "Leave safely returns through aftermath dialogue")
	finish_dialogue(demo)
	expect(demo.get_demo_state().mode == &"exploration" and demo.get_demo_state().arthur_position == world_position, "Aftermath restores the same exploration position")
	expect(demo.get_node("UI/MusicButton").is_visible_in_tree(), "Returning to exploration restores the music button")
	expect(demo.interact(), "The encounter can be replayed")
	finish_dialogue(demo)
	expect(not demo.get_demo_state().tutorial.active, "Dismissed guidance is not forced on replay")
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Real village/forest realtime handoff, coaching, physical input, pause, retry, return, and replay.")
	quit(1 if failed else 0)

func finish_dialogue(demo) -> void:
	for step in range(64):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()

func walk_right(demo, target: float) -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"run")
	for frame in range(500):
		if demo.get_demo_state().arthur_position.x >= target:
			break
		await physics_frame
	Input.action_release(&"move_right")
	Input.action_release(&"run")
	await frames(3)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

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
