extends SceneTree

var failed := false
var demo: Node
var arthur: CharacterBody2D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	for page in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	arthur = demo.get_node("Exploration/Arthur")
	var wall: Node2D = demo.get_node("Exploration/Village/TownWall")
	# Include fronts, both flanks, the central gap and map-edge routes around the art.
	for x in [70.0, 150.0, 440.0, 600.0, 740.0, 900.0, 1020.0, 1160.0, 1360.0, 1650.0, 1730.0]:
		arthur.position = Vector2(x, 500)
		arthur.velocity = Vector2.ZERO
		await hold(&"move_up", 100)
		expect(arthur.position.y > wall.position.y, "North approach at x=%s cannot enter the opaque town-wall area (got %s)" % [x, arthur.position])
		await check_visible("north-" + str(int(x)))
		var stopped_at := arthur.position
		await hold(&"move_down", 35)
		expect(arthur.position.y > stopped_at.y + 100, "Arthur can walk away from the house at x=" + str(x))
		expect(arthur.position.y > wall.position.y, "Walking away returns Arthur to the visible street")
	# Model an old hidden position with no input: it must recover, not remain invisible.
	for point in [Vector2(600, 180), Vector2(1160, 180), Vector2(440, 315), Vector2(1360, 315)]:
		arthur.position = point
		arthur.velocity = Vector2.ZERO
		await frames(4)
		expect(arthur.position.y > wall.position.y, "An already-hidden position recovers without knowing an escape route: " + str(point))
		await check_visible("recover-" + str(int(point.x)))
		var recovered := arthur.position
		await hold(&"move_down", 90)
		expect(arthur.position.y > recovered.y + 100, "Recovered Arthur remains movable")
		expect(arthur.position.y > wall.position.y, "The old hidden position no longer traps the return path")
		await check_visible("return-" + str(int(point.x)))
	arthur.position = Vector2(440, 500)
	arthur.velocity = Vector2.ZERO
	arthur.start_jump()
	await hold(&"move_up", 100)
	expect(not arthur.is_airborne and arthur.position.y > wall.position.y, "Running and hopping cannot bypass the village boundary")
	# The original scene interfaces and default opening/return spawns stay valid.
	for marker in demo.get_node("Spawns").get_children():
		if marker.name.begins_with("Village"):
			expect(arthur.movement_bounds.has_point(marker.position), "Village spawn remains on walkable ground: " + str(marker.name))
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: All house fronts/sides/gaps/map edges keep Arthur visible; hidden-position recovery, walking away, hop/run boundaries and village spawns remain valid.")
	quit(1 if failed else 0)

func hold(action: StringName, count: int) -> void:
	Input.action_press(action)
	Input.action_press(&"run")
	await frames(count)
	Input.action_release(action)
	Input.action_release(&"run")
	await frames(8)

func frames(count: int) -> void:
	for index in range(count):
		await physics_frame
	await process_frame

func check_visible(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sprite: AnimatedSprite2D = arthur.get_node("AnimatedSprite2D")
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var rect: Rect2 = sprite.get_global_transform_with_canvas() * Rect2(-texture.get_size() * 0.5, texture.get_size())
	expect(Rect2(0, 0, 1280, 720).intersects(rect), "Arthur remains inside the visible playfield: " + label)
	var previous_mode := demo.process_mode
	demo.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var with_player := root.get_texture().get_image()
	sprite.hide()
	await RenderingServer.frame_post_draw
	var without_player := root.get_texture().get_image()
	expect(with_player.get_data() != without_player.get_data(), "Arthur contributes visible rendered pixels rather than disappearing behind the houses: " + label)
	sprite.show()
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		with_player.save_png(folder.path_join(label + ".png"))
	demo.process_mode = previous_mode

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
