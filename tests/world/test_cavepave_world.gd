extends SceneTree

var failed := false
var demo: Node
var arthur: CharacterBody2D
var footsteps := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	arthur = demo.get_node("Exploration/Arthur")
	arthur.footstep.connect(func(): footsteps += 1)
	await frames(12)
	expect(footsteps == 0, "Dialogue and idle input do not trigger footsteps")
	finish_dialogue()
	await capture("01-village")
	# Ker is now solid: use the open ground below his feet, not his body.
	await walk_to(Vector2(160, 790))
	await walk_to(Vector2(440, 790))
	await walk_to(Vector2(1080, 710))
	expect(footsteps > 0, "Actual displacement triggers supplied footsteps")
	expect(demo.interact() and demo.get_demo_state().zone == &"forest", "Walk into the forest through its native exit")
	# The old straight line crossed Scar; keep the round trip physically valid.
	await walk_to(Vector2(860, 790))
	await walk_to(Vector2(1080, 790))
	await walk_to(Vector2(1450, 710))
	await capture("02-forest")
	await walk_to(Vector2(1450, 430))
	expect(demo.interact() and demo.get_demo_state().zone == &"cave", "Walk from the grove to the shoreline cave")
	expect(demo.get_demo_state().music.track.ends_with("cave.ogg"), "The cave changes the music")
	expect(not demo.get_node("Ambience").playing, "Forest ambience does not leak into the cave")
	await capture("03-quay")
	Input.action_press(&"move_left")
	Input.action_press(&"run")
	await frames(120)
	Input.action_release(&"move_left")
	Input.action_release(&"run")
	await frames(5)
	expect(arthur.position.x >= 416 and arthur.position.x < 445, "Deep water stops Arthur at the shoreline collision, not at a screen clamp (got " + str(arthur.position) + ")")
	var stopped_steps := footsteps
	Input.action_press(&"move_left")
	await frames(20)
	Input.action_release(&"move_left")
	expect(footsteps == stopped_steps, "Pushing against solid water does not produce walking sounds")
	await walk_to(Vector2(700, 640))
	await walk_to(Vector2(1170, 650))
	await challenge(&"haze", &"shore", "04-shore-battle")
	await walk_to(Vector2(1450, 650))
	expect(demo.interact() and demo.get_demo_state().zone == &"cavern", "Walk from the quay into the first biome room")
	await capture("05-cavern")
	await walk_to(Vector2(720, 630))
	await challenge(&"haze", &"cave", "06-cavern-battle")
	await walk_to(Vector2(970, 680))
	expect(demo.interact() and demo.get_demo_state().zone == &"depths", "The cavern connects to the second biome room")
	await capture("07-depths")
	await walk_to(Vector2(850, 640))
	await walk_to(Vector2(850, 460))
	await challenge(&"thrantis", &"cave", "08-thrantis-battle")
	# Follow the complete return route, not just isolated scene fixtures.
	await walk_to(Vector2(850, 680))
	await walk_to(Vector2(280, 680))
	expect(demo.interact() and demo.get_demo_state().zone == &"cavern", "Depths returns to the cavern")
	await walk_to(Vector2(280, 680))
	expect(demo.interact() and demo.get_demo_state().zone == &"cave", "Cavern returns to the quay")
	await walk_to(Vector2(680, 800))
	expect(demo.interact() and demo.get_demo_state().zone == &"forest", "Quay returns to the grove")
	await walk_to(Vector2(1450, 710))
	await walk_to(Vector2(1450, 790))
	await walk_to(Vector2(860, 790))
	await walk_to(Vector2(170, 710))
	expect(demo.interact() and demo.get_demo_state().zone == &"village", "The whole expedition returns to the village")
	# Inactive rooms must not collide, animate, or play ambience offscreen.
	for name in ["Village", "Forest", "Cave", "Cavern", "Depths"]:
		var room: ExplorationRoom = demo.get_node("Exploration/" + name)
		expect(room.get_node("Ground") is TileMapLayer, name + " is natively tiled")
		expect(room.get_node("Ground").collision_enabled == (name == "Village"), name + " collision follows room activation")
		if name != "Village":
			expect(room.process_mode == Node.PROCESS_MODE_DISABLED, name + " pauses offscreen")
	var frames_resource: SpriteFrames = arthur.get_node("AnimatedSprite2D").sprite_frames
	for clip in {&"idle": 4, &"walk": 6, &"run": 6, &"attack": 12, &"ranged": 12, &"hurt": 1}:
		expect(frames_resource.get_frame_count(clip) == {&"idle": 4, &"walk": 6, &"run": 6, &"attack": 12, &"ranged": 12, &"hurt": 1}[clip], "Updated Arthur clip is complete: " + str(clip))
	var source := JSON.parse_string(FileAccess.get_file_as_string("res://assets/cavepave/manifest.json")) as Dictionary
	for record: Dictionary in source.files:
		var path: String = "res://" + record.asset
		expect(FileAccess.get_sha256(path) == record.sha256, "Imported bytes match the provenance manifest: " + path)
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Five-room round trip using actual movement; Haze/Thrantis biome battles, music, offscreen collision/process isolation and all imported hashes.")
	quit(1 if failed else 0)

func challenge(opponent: StringName, biome: StringName, label: String) -> void:
	var before := arthur.position
	expect(demo.interact(), "Nearby challenger starts a conversation")
	finish_dialogue()
	expect(demo.get_demo_state().mode == &"battle", "Conversation enters battle")
	var battle = demo.get_node("UI/Battle")
	expect(battle.biome.id == biome and battle.get_state().scar_name.to_lower() == str(opponent), "Battle uses the current biome and supplied opponent")
	await frames(45)
	await capture(label)
	battle.set_paused(true)
	var state: Dictionary = battle.get_state()
	await frames(12)
	expect(battle.get_state() == state, "New biome battles preserve pause semantics")
	expect(demo.return_from_battle(), "New biome battle returns safely")
	finish_dialogue()
	expect(arthur.position == before and demo.get_demo_state().mode == &"exploration", "Battle preserves the original room position")
	expect(demo.get_demo_state().music.track.ends_with("cave.ogg"), "Battle return restores area music")

func finish_dialogue() -> void:
	for index in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()

func walk_to(target: Vector2) -> void:
	for tick in range(900):
		var difference := target - arthur.position
		if difference.length() < 15:
			break
		var direction := difference.normalized()
		for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
			if item[1] > 0.2:
				Input.action_press(item[0], item[1])
			else:
				Input.action_release(item[0])
		Input.action_press(&"run")
		await physics_frame
	for action in [&"move_right", &"move_left", &"move_down", &"move_up", &"run"]:
		Input.action_release(action)
	await frames(4)
	expect(arthur.position.distance_to(target) < 28, "Actual movement reaches " + str(target) + " in " + str(demo.get_demo_state().zone) + " (got " + str(arthur.position) + ")")

func frames(count: int) -> void:
	for index in range(count):
		await physics_frame
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await frames(20)
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
