extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	expect(screen.play_game(), "Actual START opens the boat introduction")
	var demo = screen.get_node("Game").get_child(0)
	var world: ContinuousWorld = demo.get_node("Exploration")
	var arthur: CharacterBody2D = world.get_node("Arthur")
	var ker = world.get_node("Cave/Ker")
	var boat: Node2D = world.get_node("Cave/_PixilFrame0")
	var spawn: Marker2D = world.get_node("Cave/BoatStart")
	var camera: Camera2D = arthur.get_node("Camera")
	var portraits: Control = demo.get_node("UI/DialoguePortraits")
	var dialogue: Control = demo.get_node("UI/DialogueDock/DialogueBox")
	await frames(2)
	expect(demo.get_demo_state().zone == &"cave" and demo.get_demo_state().mode == &"dialogue", "The opening context is Lantern Quay, not a remote village conversation")
	expect(arthur.global_position == spawn.global_position and world.is_walkable(arthur.global_position), "Arthur starts on the authored safe shore marker")
	expect(world.room_at(ker.global_position) == world.get_node("Cave") and not world.is_walkable(ker.global_position) and arthur.global_position.distance_to(ker.global_position) <= 200, "Ker occupies safe shore beside Arthur with a solid foot-level footprint")
	expect(arthur.global_position.distance_to(boat.global_position) < 350, "The starting conversation is beside the actual boat")
	expect(not world.has_node("Village/Ker"), "Ker is moved, not duplicated in the village")
	expect(demo.get_demo_state().music.track.ends_with("cave.ogg"), "The opening uses the shoreline soundtrack")
	expect(not dialogue.inline_portrait and dialogue.box_height == 200, "The production text box replaces tiny inline portraits with the VN stage")
	var state: Dictionary = portraits.get_state()
	expect(state.active and state.speaker == "Ker" and state.other_active and not state.arthur_active, "The active speaker is bright and Arthur is subdued")
	expect(state.arthur_texture.ends_with("arthur_talking_sprite.png") and state.other_texture.ends_with("ker_normal.png"), "The supplied Arthur and Ker talking artwork is used")
	var left: TextureRect = portraits.get_node("Arthur")
	var right: TextureRect = portraits.get_node("Other")
	expect(left.size.y > 400 and right.size.y > 400, "Both talking sprites are large VN characters, not icons")
	expect(is_equal_approx(left.get_global_rect().end.y, right.get_global_rect().end.y), "Different transparent canvas margins share a ground baseline")
	var textbox: Control = demo.get_node("UI/DialogueDock")
	expect(left.get_global_rect().end.y > textbox.get_global_rect().position.y and right.get_global_rect().end.y > textbox.get_global_rect().position.y, "Portrait bottoms sit behind the foreground text box")
	var early := camera.position
	await frames(45)
	expect(camera.position.x > early.x and camera.position.x < ker.global_position.x - arthur.global_position.x, "The camera eases toward Ker without snapping to a forced centre")
	var visible_world: Rect2 = world.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, root.get_visible_rect().size)
	expect(world.camera_bounds.grow(1).encloses(visible_world), "Dialogue panning uses the loose whole-world frame, not individual scene clamps")
	var camera_before := camera.position
	var text_before: String = demo.get_demo_state().dialogue_text
	demo.set_menu_suspended(true)
	await frames(15)
	expect(camera.position == camera_before and not demo.advance_dialogue() and demo.get_demo_state().dialogue_text == text_before, "Menu suspension freezes the dialogue camera and typewriter")
	demo.set_menu_suspended(false)
	await frames(3)
	var body: RichTextLabel = dialogue.find_child("Body", true, false)
	if body.visible_characters < body.text.length():
		demo.advance_dialogue()
	await capture(demo, "boat-ker-normal")
	var pages: Array[String] = []
	var expressions: Array[String] = []
	var authored: String = demo.opening_lines[0].text
	for page in range(40):
		if demo.get_demo_state().mode != &"dialogue":
			break
		if body.visible_characters < body.text.length():
			demo.advance_dialogue()
		await frames(2)
		pages.append(demo.get_demo_state().dialogue_text)
		state = portraits.get_state()
		expressions.append(state.expression)
		if state.expression in ["surprised", "scold"]:
			expect(state.other_texture.ends_with("ker_" + state.expression + ".png"), "The authored page selects the supplied Ker expression: " + state.expression)
			await capture(demo, "boat-ker-" + state.expression)
		demo.advance_dialogue()
	expect(pages.size() == 11 and pages[0] == "I'm Ker, I'm rare\nI care for the village", "The complete approved eleven-page introduction stays unchanged")
	var authored_lines := PackedStringArray()
	for line in authored.split("\n"):
		if not line.is_empty():
			authored_lines.append(line)
	expect("\n".join(pages) == "\n".join(authored_lines) and demo.opening_lines[0].text == authored, "Expressions and pagination never rewrite or drop approved dialogue")
	expect("surprised" in expressions and "scold" in expressions, "The opening actually uses the supplied expressions")
	expect(demo.get_demo_state().mode == &"exploration" and not portraits.visible, "Finishing dialogue hides the VN stage and releases exploration")
	await frames(90)
	expect(camera.position.length() < 1, "The camera gently returns to Arthur's exploration framing")
	await walk_to(world, arthur, world.get_node("Cave/Arrival").global_position)
	await walk_to(world, arthur, spawn.global_position)
	expect(ker.global_position == Vector2(1975, 3625), "Ker stays at the boat after the introduction")
	await capture(demo, "boat-exploration")
	# Exercise the public dialogue UI with a two-person exchange, all supplied
	# expression families, a missing-expression fallback and narration cleanup.
	var cases := [["Ker", "surprised", "ker_surprised.png"], ["Arthur", "angry", "arthur_talking_sprite.png"],
		["Haze", "tired", "haze_tired.png"], ["Haze", "angry", "haze_angry.png"],
		["Thrantis", "flattered", "thrantis_flattered.png"], ["Thrantis", "angry", "thrantis_angry.png"],
		["Field notes", "normal", ""]]
	var lines: Array[DialogueLine] = []
	for item in cases:
		var line := DialogueLine.new()
		line.speaker = item[0]
		line.expression = item[1]
		line.text = "Portrait verification"
		lines.append(line)
	dialogue.open(lines)
	for item in cases:
		await frames(2)
		state = portraits.get_state()
		if item[0] == "Field notes":
			expect(not state.active, "Narration hides portraits instead of showing an unrelated speaker")
		else:
			var path: String = state.arthur_texture if item[0] == "Arthur" else state.other_texture
			expect(path.ends_with(item[2]), "Supplied expression/fallback resolves: " + item[2])
			expect(state.arthur_active == (item[0] == "Arthur") and state.other_active == (item[0] != "Arthur"), "Speaker highlighting follows the current line")
		if body.visible_characters < body.text.length():
			dialogue.advance()
		dialogue.advance()
	expect(not portraits.visible, "Portraits clear on conversation completion")
	screen.queue_free()
	await process_frame
	if not failed:
		print("PASS: Actual START at boat with Ker, safe shore/route, approved verse and expressions, large bottom-anchored portraits/foreground box, speaker highlighting, bounded camera pan/restore, pause and portrait lifecycle.")
	quit(1 if failed else 0)

func walk_to(world: ContinuousWorld, arthur: CharacterBody2D, target: Vector2) -> void:
	var path := world.path_between(arthur.global_position, target)
	expect(not path.is_empty(), "The boat has a safe route to exploration")
	for point in path:
		for tick in range(150):
			var difference := point - arthur.global_position
			if difference.length() < 6:
				break
			var direction := difference.normalized() * minf(1, difference.length() / 24)
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			Input.action_press(&"run")
			await physics_frame
	for action in [&"move_right", &"move_left", &"move_down", &"move_up", &"run"]:
		Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	await frames(3)
	expect(arthur.global_position.distance_to(target) < 20, "Actual input walks away from/back to the boat")

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func capture(demo: Node, label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var previous := demo.process_mode
	demo.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var before := root.get_texture().get_image()
	var portraits: Control = demo.get_node("UI/DialoguePortraits")
	if portraits.visible:
		portraits.hide()
		await RenderingServer.frame_post_draw
		var after := root.get_texture().get_image()
		expect(before.get_data() != after.get_data(), "Large talking artwork contributes visible rendered pixels")
		expect(before.get_region(Rect2i(0, 664, 1280, 200)).get_data() == after.get_region(Rect2i(0, 664, 1280, 200)).get_data(), "Foreground text box remains fully opaque over talking sprites")
		portraits.show()
	demo.process_mode = previous
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		before.save_png(folder.path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
