extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = load("res://scenes/connected_demo.tscn").instantiate()
	root.add_child(demo)
	for page in range(40):
		if demo.get_demo_state().mode == &"dialogue":
			demo.advance_dialogue()
	var world: ContinuousWorld = demo.get_node("Exploration")
	# This fixture measures framing at open joins, not fresh-run progression.
	# Locked routes and real encounter outcomes are covered by test_rune_gates.
	for id in [&"thrantis", &"scar", &"haze"]:
		demo.record_encounter_result(id, &"victory")
	var arthur: CharacterBody2D = world.get_node("Arthur")
	var camera: Camera2D = arthur.get_node("Camera")
	var seams := {}
	for cell: Vector2i in world._floor:
		var next := cell + Vector2i.RIGHT
		if not world._floor.has(next) or world._floor[cell] == world._floor[next]:
			continue
		if world._navigation.is_point_solid(cell) or world._navigation.is_point_solid(next):
			continue
		var key: String = str(world._floor[cell].name) + "/" + str(world._floor[next].name)
		if not seams.has(key):
			seams[key] = Vector2(cell) * 50 + Vector2(25, 25)
	expect(seams.size() == 6, "All six connected-area joins have a safe crossing")
	# A narrow neighbour previously forced a large camera change half a
	# viewport before the actual scene join, while still inside the grove.
	seams["Grove framing edge"] = Vector2(9225, 2725)
	var worst_step := 0.0
	var worst_zoom := 0.0
	for seam: String in seams:
		arthur.global_position = seams[seam]
		arthur.velocity = Vector2.ZERO
		await frames(120)
		var zoom_before := camera.zoom
		var previous := camera.get_screen_center_position()
		if seam == "Grove framing edge":
			await capture("grove-before")
		Input.action_press(&"move_right")
		Input.action_press(&"run")
		for tick in range(14):
			await frames(1)
			var center := camera.get_screen_center_position()
			worst_step = maxf(worst_step, center.distance_to(previous))
			worst_zoom = maxf(worst_zoom, camera.zoom.distance_to(zoom_before))
			previous = center
		Input.action_release(&"move_right")
		Input.action_release(&"run")
		if seam != "Grove framing edge":
			expect(world.room_at(arthur.global_position) != world.room_at(seams[seam]), "Actual run input crosses " + seam)
		if seam == "Grove framing edge":
			await capture("grove-after")
		Input.action_press(&"move_left")
		Input.action_press(&"run")
		previous = camera.get_screen_center_position()
		# Allow Arthur's existing acceleration to reverse his running velocity.
		for tick in range(36):
			await frames(1)
			var center := camera.get_screen_center_position()
			worst_step = maxf(worst_step, center.distance_to(previous))
			worst_zoom = maxf(worst_zoom, camera.zoom.distance_to(zoom_before))
			previous = center
		Input.action_release(&"move_left")
		Input.action_release(&"run")
		expect(world.room_at(arthur.global_position) == world.room_at(seams[seam]), "Running back crosses the same frame: " + seam + " (offset " + str(arthur.global_position - seams[seam]) + ")")
	print("Camera seam measurements: max frame displacement=%.3f, max zoom change=%.5f" % [worst_step, worst_zoom])
	expect(worst_step < 10, "Crossing an area join never snaps the visible camera")
	expect(worst_zoom < 0.001, "Area joins keep a consistent scale instead of forced zoom changes")
	arthur.global_position = world.get_node("Cave/BoatStart").global_position
	arthur.velocity = Vector2.ZERO
	await frames(120)
	var exploration_center := camera.get_screen_center_position()
	await capture("shore-exploration")
	var lines: Array[DialogueLine] = []
	for speaker in ["Ker", "Arthur", "Field notes"]:
		var line := DialogueLine.new()
		line.speaker = speaker
		line.text = "Camera transition verification"
		lines.append(line)
	demo._open_dialogue(lines, &"exploration")
	var dialogue_step := 0.0
	for line in lines:
		var previous := camera.get_screen_center_position()
		for tick in range(90):
			await frames(1)
			var center := camera.get_screen_center_position()
			dialogue_step = maxf(dialogue_step, center.distance_to(previous))
			previous = center
		if line.speaker == "Ker":
			expect(previous.x > exploration_center.x + 40, "Dialogue visibly eases toward Ker without changing scale")
			await capture("shore-ker-focus")
		var before_pause := camera.get_screen_center_position()
		demo.set_menu_suspended(true)
		await frames(8)
		expect(camera.get_screen_center_position().is_equal_approx(before_pause), "The visible camera freezes with the menu")
		demo.set_menu_suspended(false)
		var box: Control = demo.get_node("UI/DialogueDock/DialogueBox")
		var body: RichTextLabel = box.find_child("Body", true, false)
		if body.visible_characters < body.text.length():
			demo.advance_dialogue()
		demo.advance_dialogue()
	await frames(120)
	expect(dialogue_step < 10, "Speaker changes and narration keep the visible camera transition smooth")
	expect(camera.get_screen_center_position().distance_to(exploration_center) < 1, "Closing dialogue restores the exploration frame")
	print("Camera dialogue measurement: max frame displacement=%.3f" % dialogue_step)
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: Bidirectional actual-input crossings at all six joins and the grove framing edge, constant scale, smooth dialogue speaker/return transitions and camera menu freeze.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
