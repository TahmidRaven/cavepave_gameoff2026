extends SceneTree

var failed := false
const PLACEMENTS := [
	["WheatMaze", "Scar", Vector2(625, 375), Vector2(0, 110)],
	["WheatField", "Haze", Vector2(1125, 1025), Vector2(-80, 0)],
	["Village", "Thrantis", Vector2(775, 1675), Vector2(0, 85)],
]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	expect(screen.play_game(), "Actual START opens the updated production scene")
	var game = screen.get_node("Game").get_child(0)
	finish_dialogue(game)
	var world: ContinuousWorld = game.get_node("Exploration")
	var arthur: CharacterBody2D = world.get_node("Arthur")
	expect(not world.has_node("Scar") and not world.get_node("Depths").has_node("Challenger"), "Old global Scar and depths Thrantis are removed, not duplicated")
	for x in range(11, 24):
		expect(world.get_node("Village/Limits").get_cell_source_id(Vector2i(x, 30)) == -1, "The stale invisible border does not block the marked southern clearing")
	for item in PLACEMENTS:
		var room: ExplorationRoom = world.get_node(item[0])
		var actor: Node2D = room.get_node(item[1])
		expect(actor.position == item[2] and actor.scene_file_path == "res://scenes/characters/" + item[1].to_lower() + ".tscn", "The marked " + item[1] + " is an authored character-scene instance")
		expect(world.find_children(item[1], "Node2D", true, false).size() == 1, "Exactly one world " + item[1] + " exists")
		expect(room.encounter_id == StringName(item[1].to_lower()) and room.get_encounter_actor() == actor, "The area binds its encounter to the editable " + item[1] + " node")
		expect(world.room_at(actor.global_position) == room and not world.is_walkable(actor.global_position), item[1] + " occupies real floor with a solid foot-level footprint")
		var standalone: Node2D = load(room.scene_file_path).instantiate()
		expect(standalone.has_node(item[1]) and standalone.get_node(item[1]).owner == standalone, item[1] + " exists when its area scene is opened independently of the game controller")
		standalone.free()
		var position := actor.position
		var old_point := actor.global_position
		actor.position += Vector2(200, 0)
		expect(not room.encounter_near(old_point) and room.encounter_near(actor.global_position), "Moving " + item[1] + " in the scene also moves the interaction trigger")
		actor.position = position
		arthur.global_position = world.get_node(item[0] + "/Arrival").global_position
		arthur.velocity = Vector2.ZERO
		await frames(2)
		await walk_to(world, arthur, actor.global_position + item[3])
		await frames(120)
		expect(game.get_demo_state().zone == StringName(item[0].to_lower()) and room.encounter_near(arthur.global_position), "Actual movement reaches %s in its marked room (zone %s, distance %.2f, radius %.2f)" % [item[1], game.get_demo_state().zone, arthur.global_position.distance_to(actor.global_position), room.encounter_radius])
		await capture(game, actor, item[1].to_lower() + "-marked-room")
		var before := arthur.global_position
		expect(game.interact(), "E opens " + item[1] + " at the authored node")
		finish_dialogue(game)
		var battle: Control = game.get_node("UI/Battle")
		expect(game.get_demo_state().mode == &"battle" and battle.get_state().scar_name == item[1] and battle.biome.id == room.biome, item[1] + " starts the correct encounter and area biome")
		expect(game.return_from_battle(), item[1] + " returns to the same area")
		finish_dialogue(game)
		await frames(60)
		expect(arthur.global_position == before and actor.is_visible_in_tree(), "Returning preserves " + item[1] + " and Arthur without teleporting")
	screen.queue_free()
	await process_frame
	if not failed:
		print("PASS: Scene-authored Scar in the upper maze chamber, Haze in the far-end wheat room, Thrantis in the southern village clearing; unique actors, editable-position triggers, safe movement, correct encounters and returns.")
	quit(1 if failed else 0)

func finish_dialogue(game: Node) -> void:
	for page in range(80):
		if game.get_demo_state().mode != &"dialogue":
			return
		game.advance_dialogue()

func walk_to(world: ContinuousWorld, arthur: CharacterBody2D, target: Vector2) -> void:
	var path := world.path_between(arthur.global_position, target)
	expect(not path.is_empty(), "The marked room has a safe route from its area arrival")
	if not path.is_empty() and path[-1] != target:
		path.append(target)
	for point in path:
		var reached := false
		for tick in range(150):
			var difference := point - arthur.global_position
			if difference.length() < 8:
				reached = true
				break
			var direction := difference.normalized()
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			await frames(1)
		if not reached:
			expect(false, "Movement reaches room waypoint " + str(point) + ", got " + str(arthur.global_position))
			break
	for action in [&"move_right", &"move_left", &"move_up", &"move_down"]:
		Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	await frames(2)
	expect(arthur.global_position.distance_to(target) < 20, "Actual movement reaches the marked enemy's approach point")

func capture(game: Node, actor: Node2D, label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	game.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var sprite: AnimatedSprite2D = actor.get_node("Sprite")
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var origin := sprite.offset - (texture.get_size() * 0.5 if sprite.centered else Vector2.ZERO)
	var rect: Rect2 = sprite.get_global_transform_with_canvas() * Rect2(origin, texture.get_size())
	expect(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(rect), label + " is fully on screen")
	sprite.hide()
	await RenderingServer.frame_post_draw
	var without := root.get_texture().get_image()
	expect(image.get_data() != without.get_data(), label + " contributes visible rendered pixels")
	sprite.show()
	game.process_mode = Node.PROCESS_MODE_INHERIT
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		image.save_png(folder.path_join(label + ".png"))

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
