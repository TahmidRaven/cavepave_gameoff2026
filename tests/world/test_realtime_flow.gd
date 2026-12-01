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
	expect(state.battle.columns == 8 and state.battle.arthur_hp == 600,
		"The actual Scar interaction starts the realtime arena with Arthur's requested HP")
	expect(demo.get_node("UI/Battle").find_child("Guide", true, false) == null,
		"Actual encounter entry has no extra coaching panel")
	expect(demo.get_node_or_null("UI/HUD") == null and demo.get_node_or_null("UI/MusicButton") == null, "The removed upper exploration panel cannot overlap combat HP")
	expect(state.battle.arthur == Vector2i(1, 2) and state.battle.projectiles.is_empty() and state.battle.deck.casts == 0,
		"The held dialogue E key does not fire into the fresh encounter")
	if failed:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	await capture("01-realtime-entry")
	# Physical L exercises the weapon mapping independently of dialogue E.
	await frames(2)
	send_key(KEY_L, true)
	await frames(30)
	send_key(KEY_L, false)
	expect(demo.get_demo_state().battle.scar_hp < state.battle.scar_hp and demo.get_demo_state().battle.deck.shuffles == 0,
		"Physical L fires immediately without also shuffling")
	expect(demo.get_demo_state().arthur_position == world_position, "Exploration remains frozen during the realtime fight")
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
	expect(demo.get_demo_state().battle.arthur == Vector2i(1, 2) and demo.get_demo_state().battle.arthur_hp == 600 and demo.get_demo_state().battle.scar_hp == 800 and demo.get_demo_state().battle.deck.casts == 0, "Retry restores spawn, HP and the spell deck")
	expect(demo.return_from_battle(), "Leave safely returns through aftermath dialogue")
	finish_dialogue(demo)
	expect(demo.get_demo_state().mode == &"exploration" and demo.get_demo_state().arthur_position == world_position, "Aftermath restores the same exploration position")
	var prompt: Label = demo.get_node("UI/InteractionPrompt")
	expect(prompt.is_visible_in_tree() and Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(prompt.get_global_rect()), "Returning to exploration restores only the nearby interaction prompt inside the playfield")
	expect(demo.interact(), "The encounter can be replayed")
	finish_dialogue(demo)
	expect(demo.get_demo_state().mode == &"battle" and demo.get_demo_state().battle.arthur_hp == 600, "Replay starts cleanly without restoring the removed guide")
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Real village/forest handoff, compact HUD, physical L, pause, retry, return, and replay.")
	quit(1 if failed else 0)

func finish_dialogue(demo) -> void:
	for step in range(64):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()

func walk_right(demo, target: float) -> void:
	var start: Vector2 = demo.get_demo_state().arthur_position
	var points: Array[Vector2] = []
	if demo.get_demo_state().zone == &"village":
		var ker: Node2D = demo.get_node("Exploration/Village/Ker")
		if start.x < ker.position.x and target > ker.position.x:
			# The legacy fixture must walk around Ker's real physical footprint.
			points.assign([Vector2(start.x, ker.position.y + 80), ker.position + Vector2(80, 80), Vector2(ker.position.x + 80, start.y)])
	points.append(Vector2(target, start.y))
	for point in points:
		for frame in range(500):
			var difference: Vector2 = point - demo.get_demo_state().arthur_position
			if difference.length() < 6:
				break
			var direction := difference.normalized() * minf(1.0, difference.length() / 24.0)
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			Input.action_press(&"run")
			await physics_frame
	for action in [&"move_right", &"move_left", &"move_down", &"move_up", &"run"]:
		Input.action_release(action)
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
