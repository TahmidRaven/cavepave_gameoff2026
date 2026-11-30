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
	var arthur: CharacterBody2D = world.get_node("Arthur")
	var camera: Camera2D = arthur.get_node("Camera")
	var wall_count := 0
	var penetrable := 0
	var walls: Array[Rect2] = []
	for sprite in world.get_node("WheatMaze").find_children("*", "Sprite2D", true, false):
		if not sprite.texture.resource_path.ends_with("wheat_maze.png"):
			continue
		wall_count += 1
		var rect: Rect2 = sprite.global_transform * sprite.get_rect()
		var collision: CollisionShape2D = sprite.get_parent().get_node("Body/Collision")
		walls.append(collision.global_transform * Rect2(-collision.shape.size * 0.5, collision.shape.size))
		for fraction in [0.25, 0.5, 0.75]:
			if world.is_walkable(Vector2(rect.get_center().x, rect.position.y + rect.size.y * fraction)):
				penetrable += 1
	expect(wall_count > 20 and penetrable == 0, "Every wheat maze wall blocks its upper, middle and lower footprint (penetrable samples: %d)" % penetrable)
	for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var tested := false
		for wall in walls:
			var distance: float = wall.size.x * 0.5 + 30 if axis.x != 0 else wall.size.y * 0.5 + 30
			var start: Vector2 = wall.get_center() - axis * distance
			if axis.x != 0:
				start.y = wall.position.y + wall.size.y * 0.25
			if not world.is_walkable(start):
				continue
			arthur.global_position = start
			arthur.velocity = Vector2.ZERO
			var action: StringName = {Vector2.LEFT: &"move_left", Vector2.RIGHT: &"move_right", Vector2.UP: &"move_up", Vector2.DOWN: &"move_down"}[axis]
			Input.action_press(action)
			Input.action_press(&"run")
			Input.action_press(&"jump")
			await frames(45)
			expect(not wall.has_point(arthur.global_position) and arthur.get_slide_collision_count() > 0,
				"Native wheat wall collision blocks running/hopping from " + str(axis))
			for held in [action, &"run", &"jump"]:
				Input.action_release(held)
			arthur.velocity = Vector2.ZERO
			await frames(4)
			tested = true
			break
		expect(tested, "There is a walkable wall approach for " + str(axis))
	for area in ["Cave", "WheatMaze", "WheatField"]:
		var room: ExplorationRoom = world.get_node(area)
		var ground: TileMapLayer = room.get_node("Ground")
		var terrain := ground.get_used_rect()
		var rect := Rect2(ground.to_global(Vector2(terrain.position) * 50), Vector2(terrain.size) * 50)
		var target: Vector2 = room.get_node("Arrival").global_position
		if area == "Cave":
			target = rect.position + Vector2(225, rect.size.y - 225)
		arthur.global_position = world.constrain_position(target, target)
		arthur.velocity = Vector2.ZERO
		camera.reset_smoothing()
		await frames(40)
		camera.force_update_scroll()
		var view: Rect2 = world.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, root.get_visible_rect().size)
		expect(camera.zoom.is_equal_approx(Vector2.ONE * demo.exploration_camera_zoom),
			area + " retains the same exploration scale instead of zooming to fit its terrain")
		expect(world.camera_bounds.grow(1).encloses(view), area + " uses the shared whole-world frame")
		expect(camera.limit_top == int(world.camera_bounds.position.y) and camera.limit_bottom == int(world.camera_bounds.end.y),
			area + " never clamps the camera to individual scene edges")
		await capture(area.to_lower() + "-camera")
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: Full wheat maze wall footprints and consistent shared-world camera framing at shoreline, maze and field edges.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		root.get_texture().get_image().save_png(folder.path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
