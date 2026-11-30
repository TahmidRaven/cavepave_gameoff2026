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
	var ground: TileMapLayer = world.get_node("Village/Ground")
	expect(ground.get_cell_tile_data(Vector2i(0, 17)).get_collision_polygon_points(0, 0).size() == 5,
		"Only the exposed doorway corner gets a local collision bevel")
	var original := load("res://resources/cavepave/tiles/connected.tres") as TileSet
	var atlas := original.get_source(0) as TileSetAtlasSource
	expect(atlas.get_tile_data(Vector2i(6, 4), 0).get_collision_polygon_points(0, 0).size() == 4,
		"The source boundary tile retains its full solid collision")
	arthur.global_position = world.get_node("Depths/Arrival").global_position
	arthur.velocity = Vector2.ZERO
	await frames(2)
	await walk_route(world, arthur, world.get_node("Village/Arrival").global_position)
	await walk_route(world, arthur, world.get_node("Depths/Arrival").global_position)
	var samples: Array[Vector2] = []
	for cell: Vector2i in world._floor:
		var next := cell + Vector2i.RIGHT
		if not world._floor.has(next):
			continue
		if world._floor[cell].name != &"Depths" or world._floor[next].name != &"Village":
			continue
		if world._navigation.is_point_solid(cell) or world._navigation.is_point_solid(next):
			continue
		samples.append(Vector2(cell) * 50 + Vector2(25, 25))
	expect(not samples.is_empty(), "Depths and Village have an open painted crossing")
	for point in samples:
		for direction in [1.0, -1.0]:
			for running in [false, true]:
				await cross(arthur, point, direction, 0, running)
	for point in [samples.front(), samples.back()]:
		for direction in [1.0, -1.0]:
			for offset in [-20.0, 20.0]:
				for running in [false, true]:
					await cross(arthur, point, direction, offset, running)
	# The bevel is not a hole through the neighbouring solid boundary.
	arthur.global_position = Vector2(7675, 2775)
	arthur.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press(&"move_right")
	Input.action_press(&"run")
	await frames(36)
	Input.action_release(&"move_right")
	Input.action_release(&"run")
	expect(arthur.global_position.x < 7700 and world.is_walkable(arthur.global_position), "The solid boundary above the opening still blocks movement")
	arthur.global_position = Vector2(7650, 2925)
	arthur.velocity = Vector2.ZERO
	await frames(120)
	await capture("depths-village-join")
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: Actual walk/run approaches and all Depths/Village doorway rows/edges cross in both directions with zero stopped ticks or teleports; source tiles and surrounding walls remain solid.")
	quit(1 if failed else 0)

func cross(arthur: CharacterBody2D, point: Vector2, direction: float, offset: float, running: bool) -> void:
	arthur.global_position = point if direction > 0 else point + Vector2(50, 0)
	arthur.velocity = Vector2.ZERO
	await frames(2)
	if offset != 0:
		var vertical: StringName = &"move_down" if offset > 0 else &"move_up"
		Input.action_press(vertical)
		var target_y := arthur.global_position.y + offset
		for tick in range(20):
			if absf(arthur.global_position.y - target_y) < 2:
				break
			await frames(1)
		Input.action_release(vertical)
		arthur.velocity = Vector2.ZERO
	var start := arthur.global_position
	var action: StringName = &"move_right" if direction > 0 else &"move_left"
	Input.action_press(action)
	if running:
		Input.action_press(&"run")
	var stops := 0
	var worst_stop := 0
	for tick in range(24):
		var before := arthur.global_position
		await frames(1)
		expect(arthur.global_position.distance_to(before) <= 7, "Native collision sliding never teleports Arthur past the corner")
		if tick > 3 and arthur.global_position.distance_to(before) < 0.1:
			stops += 1
		else:
			stops = 0
		worst_stop = maxi(worst_stop, stops)
	Input.action_release(action)
	Input.action_release(&"run")
	var colliders: Array[String] = []
	for index in range(arthur.get_slide_collision_count()):
		var collider := arthur.get_slide_collision(index).get_collider() as Node
		colliders.append(str(collider.get_path()))
	print("Join crossing: start=%s end=%s direction=%s running=%s stopped_ticks=%d colliders=%s" % [start, arthur.global_position, direction, running, worst_stop, colliders])
	expect((arthur.global_position.x - start.x) * direction > 50 and worst_stop == 0,
		"Held movement crosses Depths/Village without catching at " + str(point) + ": " + str(colliders))
	arthur.velocity = Vector2.ZERO
	await frames(2)

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))

func walk_route(world: ContinuousWorld, arthur: CharacterBody2D, target: Vector2) -> void:
	var path := world.path_between(arthur.global_position, target)
	expect(not path.is_empty(), "The normal approach has a continuous route to " + str(target))
	for point in path:
		var stalls := 0
		for tick in range(120):
			var difference := point - arthur.global_position
			if difference.length() < 8:
				break
			var direction := difference.normalized()
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			var before := arthur.global_position
			await frames(1)
			stalls = stalls + 1 if arthur.global_position.distance_to(before) < 0.05 else 0
			if stalls > 15:
				var colliders: Array[String] = []
				for index in range(arthur.get_slide_collision_count()):
					colliders.append(str(arthur.get_slide_collision(index).get_collider().get_path()))
				expect(false, "Normal approach sticks at %s toward %s; colliders=%s" % [arthur.global_position, point, colliders])
				break
		if arthur.global_position.distance_to(point) > 12:
			expect(false, "The continuous approach reaches " + str(point) + ", got " + str(arthur.global_position))
			break
	for action in [&"move_right", &"move_left", &"move_up", &"move_down"]:
		Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	await frames(2)
	expect(arthur.global_position.distance_to(target) < 20, "Normal movement reaches the other area's arrival")

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
