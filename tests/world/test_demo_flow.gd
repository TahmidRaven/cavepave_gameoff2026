extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	var initial: Dictionary = demo.get_demo_state()
	expect(initial.mode == &"dialogue" and initial.zone == &"village", "The village introduction still starts in dialogue")
	expect(initial.music.track.ends_with("titlescreen.mp3") and initial.music.playing, "The supplied title music plays")
	expect(control_hints(demo).size() == 1, "Exploration controls appear once, inside dialogue")
	for hint in control_hints(demo):
		expect(hint.get_theme_color("font_color") == Color.WHITE, "The reviewed exploration controls remain white")
		expect(Rect2(32, 730, 1216, 124).encloses(hint.get_global_rect()), "Controls remain contained in the compact dialogue dock")
	var bodies: Array[Node] = demo.find_children("*", "RichTextLabel", true, false)
	expect(bodies[0].horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "Dialogue paragraphs remain centered")
	Input.action_press(&"move_right")
	await frames(10)
	Input.action_release(&"move_right")
	expect(demo.get_demo_state().arthur_position == initial.arthur_position, "Dialogue freezes exploration")
	demo.advance_dialogue()
	var revealed: String = demo.get_demo_state().dialogue_text
	for key in [KEY_ENTER, KEY_SPACE]:
		send_key(key)
		await process_frame
	expect(demo.get_demo_state().dialogue_text == revealed, "Only E advances keyboard dialogue, not Enter or Space")
	demo.advance_dialogue()
	demo.advance_dialogue()
	expect(demo.get_demo_state().dialogue_text == "Welcome to this passage\nIt's the first page", "The next page continues Ker's supplied verse, not yesterday's Field notes")
	await capture("01-village-dialogue")
	# A real GUI pointer/touch route exercises the authored Continue button too.
	if DisplayServer.get_name() != "headless":
		var touch := InputEventScreenTouch.new()
		touch.position = Vector2(10, 10)
		touch.pressed = true
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame
		var button: Button = demo.get_node("UI/DialogueDock/DialogueBox/Panel/Row/Actions/ContinueButton")
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.position = button.get_global_rect().get_center()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			Input.parse_input_event(click)
			Input.flush_buffered_events()
		await process_frame
	else:
		demo.advance_dialogue()
	# Normal-speed frames may already type the next page's first characters.
	# Reveal it through the public dialogue action, then verify the actual verse.
	var next_verse := "You dare, my dear friend?\nIt's nightmare and warfare"
	if demo.get_demo_state().dialogue_text != next_verse:
		demo.advance_dialogue()
	expect(demo.get_demo_state().mode == &"dialogue" and demo.get_demo_state().dialogue_text == next_verse,
		"Continue advances to the next verse page instead of closing the full conversation")
	for step in range(64):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	expect(demo.get_demo_state().mode == &"exploration" and control_hints(demo).is_empty(), "Finishing dialogue hides its controls without an input leak")
	demo.set_music_muted(true)
	expect(demo.get_demo_state().music.muted, "Supplied music can be muted")
	demo.set_music_muted(false)
	await walk_right(demo, 1080.0)
	expect(prompts(demo) == ["Press E to enter the forest."], "The village exit has a contextual Press E prompt")
	expect(demo.interact(), "The trail enters the forest")
	expect(prompts(demo) == ["Press E to return to the village."], "Zone changes refresh prompts synchronously")
	expect(demo.interact() and demo.get_demo_state().zone == &"village", "The forest entrance still returns to the village")
	expect(demo.interact(), "The village can enter the forest again")
	await walk_right(demo, 500.0)
	expect(prompts(demo).is_empty(), "Prompts disappear between interaction points")
	await walk_right(demo, 860.0)
	expect(prompts(demo) == ["Press E to talk to Scar."], "Scar retains his contextual interaction prompt")
	expect(demo.interact(), "Scar opens dialogue")
	expect(prompts(demo).is_empty() and control_hints(demo).size() == 1, "Scar dialogue hides the world prompt and shows conversation controls")
	demo.advance_dialogue()
	await capture("02-forest-dialogue")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.get_region(Rect2i(4, 610, 16, 32)).get_data() == image.get_region(Rect2i(4, 760, 16, 32)).get_data(), "The forest floor continues beneath dialogue without a village road band")
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Preserved exploration, supplied music, dialogue layout/input, floor continuity, and immediate prompts.")
	quit(1 if failed else 0)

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

func control_hints(demo) -> Array[Label]:
	var hints: Array[Label] = []
	for label in demo.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("WASD / arrows  move"):
			hints.append(label)
	return hints

func prompts(demo) -> Array[String]:
	var result: Array[String] = []
	for label in demo.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("Press E"):
			result.append(label.text)
	return result

func send_key(key: Key) -> void:
	for pressed in [true, false]:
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
