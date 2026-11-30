extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = load("res://scenes/connected_demo.tscn").instantiate()
	root.add_child(demo)
	finish_dialogue(demo)
	var world: ContinuousWorld = demo.get_node("Exploration")
	var arthur: CharacterBody2D = world.get_node("Arthur")
	var maze: ExplorationRoom = world.get_node("WheatMaze")
	var haze: AnimatedSprite2D = maze.get_node("Challenger")
	var marker: Marker2D = maze.get_node("Encounter")
	var arrival: Marker2D = maze.get_node("Arrival")
	var count := 0
	for child in world.get_children():
		if child is ExplorationRoom and child.encounter_id == &"haze":
			count += 1
	expect(count == 1 and maze.encounter_id == &"haze", "Production has exactly one Haze, in Wheat Maze")
	for area in ["Cave", "Cavern", "Forest"]:
		var room: ExplorationRoom = world.get_node(area)
		expect(room.encounter_id.is_empty() and not room.has_node("Challenger") and not room.has_node("Encounter"), "No invisible trigger or duplicate Haze remains in " + area)
	expect(marker.position == maze.encounter_position and haze.position == marker.position - Vector2(0, 40), "Haze's artwork and interaction marker share the same ground location")
	expect(world.is_walkable(marker.global_position), "Haze stands on safe walkable ground")
	expect(marker.global_position.distance_to(arrival.global_position) <= 225, "Haze is easy to find in the maze's arrival corridor")
	var scar: Node2D = world.get_node("Scar")
	expect(marker.global_position.distance_to(scar.global_position) > demo.scar_interaction_radius + maze.encounter_radius, "Haze's interaction area does not overlap Scar's")
	arthur.global_position = arrival.global_position
	arthur.velocity = Vector2.ZERO
	await frames(120)
	await verify_visible(demo, haze)
	var target := marker.global_position + Vector2(0, -60)
	await walk_to(world, arthur, target)
	expect(demo.get_demo_state().zone == &"wheatmaze" and maze.encounter_near(arthur.global_position), "Walking along the maze corridor reaches Haze's interaction area")
	expect(demo.interact(), "E starts the visible maze challenger")
	var portraits: Control = demo.get_node("UI/DialoguePortraits")
	expect(portraits.get_state().speaker == "Haze", "The approached NPC opens Haze's talking portrait, not Scar's")
	finish_dialogue(demo)
	var battle: Control = demo.get_node("UI/Battle")
	expect(demo.get_demo_state().mode == &"battle" and battle.get_state().scar_name == "Haze" and battle.biome.id == maze.biome, "Haze starts the correct encounter with the maze's authored biome")
	var before := arthur.global_position
	expect(demo.return_from_battle(), "Haze's encounter can return to exploration")
	finish_dialogue(demo)
	await frames(60)
	expect(arthur.global_position == before and haze.is_visible_in_tree(), "Battle return preserves the visible Haze and Arthur's position")
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: One Haze in Wheat Maze's arrival corridor, no shore/cavern/grove copies or triggers, unobstructed rendered artwork, safe approach and correct dialogue/battle/return.")
	quit(1 if failed else 0)

func finish_dialogue(demo: Node) -> void:
	for page in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			return
		demo.advance_dialogue()

func walk_to(world: ContinuousWorld, arthur: CharacterBody2D, target: Vector2) -> void:
	var path := world.path_between(arthur.global_position, target)
	expect(not path.is_empty(), "A safe route connects the arrival path to Haze")
	for point in path:
		for tick in range(120):
			var difference := point - arthur.global_position
			if difference.length() < 6:
				break
			var direction := difference.normalized() * minf(1, difference.length() / 24)
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			await physics_frame
	for action in [&"move_right", &"move_left", &"move_down", &"move_up"]:
		Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	await frames(3)
	expect(arthur.global_position.distance_to(target) < 20, "Actual movement reaches the visible Haze")

func verify_visible(demo: Node, haze: AnimatedSprite2D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	demo.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	var full := root.get_texture().get_image()
	var texture := haze.sprite_frames.get_frame_texture(haze.animation, haze.frame)
	var rect: Rect2 = haze.get_global_transform_with_canvas() * Rect2(-texture.get_size() * 0.5, texture.get_size())
	expect(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(rect), "Haze's full sprite is on screen from the arrival path")
	var region := Rect2i(rect.grow(2)).intersection(Rect2i(Vector2i.ZERO, full.get_size()))
	haze.hide()
	await RenderingServer.frame_post_draw
	var without := root.get_texture().get_image()
	var visible_pixels := different_pixels(full, without, region)
	var props := demo.get_node("Exploration").find_children("*", "Sprite2D", true, false)
	var visibility: Array[bool] = []
	for prop: Sprite2D in props:
		visibility.append(prop.visible)
		prop.hide()
	haze.show()
	await RenderingServer.frame_post_draw
	var clear := root.get_texture().get_image()
	haze.hide()
	await RenderingServer.frame_post_draw
	var clear_without := root.get_texture().get_image()
	var full_pixels := different_pixels(clear, clear_without, region)
	print("Haze visible pixels: %d/%d" % [visible_pixels, full_pixels])
	expect(full_pixels > 500 and visible_pixels >= full_pixels * 0.95, "At least 95% of Haze's artwork is visible without foreground occlusion")
	for index in range(props.size()):
		props[index].visible = visibility[index]
	haze.show()
	demo.process_mode = Node.PROCESS_MODE_INHERIT
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		full.save_png(folder.path_join("haze-maze-arrival.png"))

func different_pixels(a: Image, b: Image, region: Rect2i) -> int:
	var count := 0
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				count += 1
	return count

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
