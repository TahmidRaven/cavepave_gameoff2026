extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	await process_frame
	var initial: Dictionary = demo.get_demo_state()
	expect(initial.mode == &"dialogue" and initial.zone == &"village", "The village introduction still starts in dialogue")
	expect(demo.get_node_or_null("UI/HUD") == null and demo.get_node_or_null("UI/MusicButton") == null,
		"The crowded upper exploration banner and duplicate music control are removed")
	expect(not demo.get_node("UI/InteractionPrompt").is_visible_in_tree(), "Dialogue does not show redundant instructions above the conversation")
	expect(initial.arthur_position == Vector2(160, 710) and demo.get_node("Exploration/Village/Ker").position == Vector2(340, 710) and demo.get_node("Exploration/Scar").position == Vector2(970, 702),
		"Arthur, Ker and exploration Scar move down one 50px ground tile, without changing their horizontal placement")
	for marker in demo.get_node("Spawns").get_children():
		expect(marker.position.y == 710, "Every exploration entry/return spawn uses the lowered ground line")
	expect(demo.movement_bounds == Rect2(70, 430, 1660, 490), "Village exploration stays on visible ground in front of the opaque house backdrop")
	expect(demo.get_node("UI/Battle/Arena/Fighters/Arthur").spawn_cell == Vector2i(1, 2) and demo.get_node("UI/Battle/Arena/Fighters/Scar").spawn_cell == Vector2i(6, 2),
		"The requested visual placement change does not move either battle-grid spawn")
	expect(initial.music.track.ends_with("firstbiome.ogg") and initial.music.playing, "The new supplied village music plays")
	expect(control_hints(demo).size() == 1, "Exploration controls appear once, inside dialogue")
	for hint in control_hints(demo):
		expect(hint.get_theme_color("font_color") == Color.WHITE, "The reviewed exploration controls remain white")
		expect(Rect2(32, 730, 1216, 124).encloses(hint.get_global_rect()), "Controls remain contained in the compact dialogue dock")
	var dialogue: Control = demo.get_node("UI/DialogueDock/DialogueBox")
	var panel: Control = dialogue.get_node("Panel")
	var body: RichTextLabel = dialogue.find_child("Body", true, false)
	var speaker: Label = dialogue.find_child("Speaker", true, false)
	var context: Label = dialogue.find_child("ContextHint", true, false)
	var continuation: Label = dialogue.find_child("ContinueHint", true, false)
	expect(context.get_parent().name == "Footer" and context.get_global_rect().position.y >= body.get_global_rect().end.y,
		"Dialogue controls sit in a bottom footer below the conversation")
	expect(context.text.count("|") == 4, "Pipes separate all five exploration/menu-control groups")
	expect(is_equal_approx(body.get_global_rect().get_center().x, panel.get_global_rect().get_center().x),
		"Dialogue text is centered across the whole panel, not offset by a side action column")
	expect(is_equal_approx(speaker.get_global_rect().position.x, context.get_global_rect().position.x) and is_equal_approx(context.get_global_rect().get_center().y, continuation.get_global_rect().get_center().y),
		"Speaker/footer left edges and keyboard continuation/footer baselines align")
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
	expect(demo.get_demo_state().dialogue_text == "Welcome to this passage", "The next page continues Ker's verse without the user-rejected first-page line")
	await capture("01-village-dialogue")
	# A real GUI pointer/touch route exercises the authored Continue button too.
	if DisplayServer.get_name() != "headless":
		var touch := InputEventScreenTouch.new()
		touch.position = Vector2(10, 10)
		touch.pressed = true
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame
		var button: Button = dialogue.find_child("ContinueButton", true, false)
		expect(panel.get_global_rect().encloses(button.get_global_rect()) and body.get_content_height() <= body.size.y,
			"The touch footer fits without clipping the two-line verse or Continue button")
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
	expect(prompts(demo) == ["Press E · Forest"], "The village exit has a contextual Press E prompt")
	expect(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(demo.get_node("UI/InteractionPrompt").get_global_rect()), "The nearby prompt stays on screen at the right-side exit")
	expect(demo.interact(), "The trail enters the forest")
	expect(demo.get_demo_state().arthur_position.y == 710, "The forest entry preserves the lowered exploration placement")
	expect(prompts(demo) == ["Press E · Village"], "Zone changes refresh prompts synchronously")
	expect(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(demo.get_node("UI/InteractionPrompt").get_global_rect()), "The nearby prompt stays on screen at the left-side exit")
	expect(demo.interact() and demo.get_demo_state().zone == &"village", "The forest entrance still returns to the village")
	expect(demo.get_demo_state().arthur_position.y == 710, "Returning to the village does not reset the old vertical position")
	expect(demo.interact(), "The village can enter the forest again")
	await walk_right(demo, 500.0)
	expect(prompts(demo).is_empty(), "Prompts disappear between interaction points")
	expect(not demo.get_node("UI/InteractionPrompt").is_visible_in_tree(), "No generic upper-panel text replaces the removed banner between interactions")
	await walk_right(demo, 860.0)
	expect(demo.get_demo_state().arthur_position.y == 710, "Actual movement cannot clamp Arthur back to the old ground line")
	expect(prompts(demo) == ["Press E to talk to Scar."], "Scar retains his contextual interaction prompt")
	expect(demo.interact(), "Scar opens dialogue")
	expect(prompts(demo).is_empty() and control_hints(demo).size() == 1, "Scar dialogue hides the world prompt and shows conversation controls")
	demo.advance_dialogue()
	await capture("02-forest-dialogue")
	expect(demo.get_node("Exploration/Forest/Ground") is TileMapLayer,
		"The forest uses editable native tiles instead of the previous corridor floor band")
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Preserved exploration, supplied music, dialogue layout/input, floor continuity, and immediate prompts.")
	quit(1 if failed else 0)

func walk_right(demo, target: float) -> void:
	var start: Vector2 = demo.get_demo_state().arthur_position
	var points: Array[Vector2] = []
	if demo.get_demo_state().zone == &"village":
		var ker: Node2D = demo.get_node("Exploration/Village/Ker")
		if start.x < ker.position.x and target > ker.position.x:
			# Walk around the newly solid Ker, without moving the authored actor.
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

func control_hints(demo) -> Array[Label]:
	var hints: Array[Label] = []
	for label in demo.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("WASD / arrows"):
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
