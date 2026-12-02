extends SceneTree

var failed := false
var demo: Node
var world: Node2D
var arthur: CharacterBody2D
var visited: Array[StringName] = []
var footsteps := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not ResourceLoader.exists("res://scenes/connected_demo.tscn"):
		expect(false, "The production continuous-world scene exists")
		quit(1)
		return
	var screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	expect(screen.play_game(), "START opens the connected exploration world")
	demo = screen.get_node("Game").get_child(0)
	world = demo.get_node("Exploration")
	arthur = world.get_node("Arthur")
	arthur.footstep.connect(func(): footsteps += 1)
	# Geometry round trip uses completed progression. The independent gate
	# fixture verifies fresh-run locks and awards from real arena outcomes.
	for id in [&"thrantis", &"scar", &"haze"]:
		demo.record_encounter_result(id, &"victory")
	var safe_cells := {}
	for cell in world._floor:
		if not world._navigation.is_point_solid(cell):
			safe_cells[cell] = true
	var reached := {}
	var queue: Array[Vector2i] = [safe_cells.keys()[0]]
	reached[queue[0]] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for axis in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + axis
			if safe_cells.has(next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	expect(reached.size() == safe_cells.size(), "Every safe navigation tile belongs to one connected component")
	expect(demo.scene_file_path == "res://scenes/connected_demo.tscn", "The actual main screen uses the connected map, not an optional preview")
	expect(demo.get_demo_state().mode == &"dialogue", "Ker still opens the game with approved dialogue")
	await capture("00-ker-opening")
	finish_dialogue()
	for area in ["Village", "Forest", "Cave", "Cavern", "Depths", "WheatMaze", "WheatField"]:
		var room: ExplorationRoom = world.get_node(area)
		expect(room.scene_file_path.begins_with("res://scenes/world/connected/"), area + " stays a separately instanced scene")
		expect(room.visible and room.get_node("Ground").collision_enabled, area + " remains present and collidable across joins")
	await capture("01-shoreline")
	for area in ["Forest", "WheatMaze", "WheatField", "Village", "Depths", "Cavern", "Cave", "Village"]:
		await walk_to(world.get_node(area + "/Arrival").global_position)
		if failed:
			screen.queue_free()
			await process_frame
			quit(1)
			return
		expect(demo.get_demo_state().zone == StringName(area.to_lower()), "Walking alone enters " + area)
		await capture(area.to_lower())
	for area in [&"village", &"forest", &"wheatmaze", &"wheatfield", &"depths", &"cavern", &"cave"]:
		expect(area in visited, "The actual-input round trip visits " + str(area))
	var house: CollisionShape2D = world.get_node("Village/VillageProps_PixilFrame0/Body/Collision")
	var house_size: Vector2 = house.shape.size
	await walk_to(house.global_position + Vector2(0, house_size.y * 0.5 + 50))
	Input.action_press(&"move_up")
	Input.action_press(&"run")
	await frames(90)
	Input.action_release(&"move_up")
	Input.action_release(&"run")
	await frames(10)
	expect(arthur.global_position.y > house.global_position.y + house_size.y * 0.5 + 8, "Physical house collisions stop Arthur before the opaque house footprint")
	await capture("house-front")
	await walk_to(world.get_node("Cave/WaterEdge").global_position)
	Input.action_press(&"move_left")
	Input.action_press(&"run")
	Input.action_press(&"jump")
	await frames(1)
	Input.action_release(&"jump")
	await frames(120)
	var stopped_at_water := arthur.global_position
	var stopped_steps := footsteps
	await frames(30)
	expect(arthur.global_position == stopped_at_water and footsteps == stopped_steps, "Water collision stops displacement and footsteps even while running against it")
	expect(not arthur.is_airborne and arthur.global_position.x > 1608, "Hopping cannot bypass the physical shoreline collision or fall into water")
	Input.action_release(&"move_left")
	Input.action_release(&"run")
	await frames(8)
	# Deliberately invalid world positions cannot strand Arthur in water or void.
	arthur.global_position = Vector2(1000, 1000)
	await frames(4)
	expect(world.is_walkable(arthur.global_position), "Invalid positions recover onto real walkable ground")
	arthur.global_position = house.global_position
	await frames(4)
	expect(world.is_walkable(arthur.global_position), "An invalid position inside a house footprint recovers without trapping Arthur")
	await capture("house-recovery")
	await walk_to(world.get_node("WheatMaze/Scar").global_position + Vector2(0, 90))
	await challenge(&"scar", &"forest")
	await walk_to(world.get_node("WheatField/Haze").global_position + Vector2(-70, 0))
	await challenge(&"haze", &"forest")
	await walk_to(world.get_node("Village/Thrantis").global_position + Vector2(0, 70))
	await challenge(&"thrantis", &"forest")
	var stopped := arthur.global_position
	var leaves: Node2D = world.get_node("Village/Leaves")
	var leaf_clock: float = leaves.material.get_shader_parameter("animation_time")
	demo.set_menu_suspended(true)
	await frames(12)
	expect(arthur.global_position == stopped, "Menu suspension freezes continuous exploration")
	expect(float(leaves.material.get_shader_parameter("animation_time")) == leaf_clock, "Menu suspension freezes connected-world shader clocks")
	demo.set_menu_suspended(false)
	await frames(4)
	expect(world.is_walkable(arthur.global_position), "Resume preserves the same safe world position")
	screen.queue_free()
	await process_frame
	if not failed:
		print("PASS: Production START uses seven individual scene instances; actual-input continuous round trip, no teleporting, area audio, invalid-position recovery, Scar/Haze/Thrantis battle returns and menu suspension.")
	quit(1 if failed else 0)

func walk_to(target: Vector2) -> void:
	var path: PackedVector2Array = world.path_between(arthur.global_position, target)
	expect(not path.is_empty(), "A real walkable route connects " + str(arthur.global_position) + " to " + str(target))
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
			var before := arthur.global_position
			await physics_frame
			expect(arthur.global_position.distance_to(before) <= 7, "Crossing a join never teleports Arthur")
			var zone: StringName = demo.get_demo_state().zone
			if zone not in visited:
				visited.append(zone)
		if arthur.global_position.distance_to(point) > 10:
			expect(false, "Movement reaches path waypoint " + str(point) + " (got " + str(arthur.global_position) + ")")
			break
	for action in [&"move_right", &"move_left", &"move_down", &"move_up", &"run"]:
		Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	await frames(3)
	expect(arthur.global_position.distance_to(target) < 20, "Continuous traversal reaches " + str(target))
	var outdoor: bool = demo.get_demo_state().zone in [&"village", &"forest", &"wheatmaze", &"wheatfield"]
	expect(demo.get_demo_state().music.track.ends_with("firstbiome.ogg" if outdoor else "cave.ogg"), "Walking changes the area soundtrack without E")

func challenge(opponent: StringName, biome: StringName) -> void:
	var before := arthur.global_position
	expect(demo.interact(), "E starts the nearby " + str(opponent) + " conversation")
	finish_dialogue()
	var battle = demo.get_node("UI/Battle")
	expect(demo.get_demo_state().mode == &"battle", "The connected world enters real combat")
	expect(battle.biome.id == biome and battle.get_state().scar_name.to_lower() == str(opponent), "The encounter retains opponent and biome")
	await frames(8)
	expect(arthur.global_position == before, "Combat does not move the exploration actor")
	expect(demo.return_from_battle(), "The encounter returns to the connected world")
	finish_dialogue()
	expect(arthur.global_position == before and world.is_walkable(before), "Battle return preserves the exact safe world position")

func finish_dialogue() -> void:
	for page in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			return
		demo.advance_dialogue()

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await frames(30)
	demo.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var with_player := root.get_texture().get_image()
	var sprite: AnimatedSprite2D = arthur.get_node("AnimatedSprite2D")
	sprite.hide()
	await RenderingServer.frame_post_draw
	var without_player := root.get_texture().get_image()
	expect(with_player.get_data() != without_player.get_data(), "Arthur contributes visible pixels in the connected world: " + label)
	sprite.show()
	demo.process_mode = Node.PROCESS_MODE_INHERIT
	if OS.get_cmdline_user_args().is_empty():
		return
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	with_player.save_png(folder.path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
