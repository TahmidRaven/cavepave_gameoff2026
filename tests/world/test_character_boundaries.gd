extends SceneTree

var failed := false
const CHARACTERS := ["ker", "scar", "haze", "thrantis"]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	await frames(2)
	var start: Button = screen.find_child("PlayButton", true, false)
	expect(start.has_focus(), "START retains keyboard focus")
	expect(start.get_theme_stylebox("focus") is StyleBoxEmpty, "Focused START has no rectangular outline")
	await capture("start-no-outline")
	screen.queue_free()
	await process_frame
	for character in CHARACTERS:
		var actor: Node2D = load("res://scenes/characters/" + character + ".tscn").instantiate()
		var arthur = load("res://scenes/characters/arthur.tscn").instantiate()
		actor.position = Vector2(500, 450)
		arthur.position = actor.position + Vector2(0, 90)
		root.add_child(actor)
		root.add_child(arthur)
		await frames(2)
		var footprint: StaticBody2D = actor.get_node("Footprint")
		expect((footprint.collision_layer & arthur.collision_mask) != 0, character + " shares Arthur's physical collision layer")
		for jumping in [false, true]:
			for approach in [[Vector2.DOWN, &"move_up"], [Vector2.UP, &"move_down"], [Vector2.RIGHT, &"move_left"], [Vector2.LEFT, &"move_right"]]:
				arthur.position = actor.position + approach[0] * 90
				arthur.velocity = Vector2.ZERO
				arthur.is_airborne = false
				arthur.jump_height = 0.0
				arthur.jump_velocity = 0.0
				await frames(2)
				if jumping:
					arthur.start_jump()
				Input.action_press(approach[1])
				Input.action_press(&"run")
				await frames(28)
				expect((arthur.position - actor.position).dot(approach[0]) > 0.0 and hits_body(arthur, footprint), "Actual running%s cannot cross %s from %s" % ["/hopping" if jumping else "", character, approach[0]])
				Input.action_release(approach[1])
				Input.action_release(&"run")
				arthur.velocity = Vector2.ZERO
		actor.hide()
		arthur.position = actor.position + Vector2(0, 90)
		arthur.is_airborne = false
		arthur.jump_height = 0.0
		arthur.jump_velocity = 0.0
		await frames(2)
		Input.action_press(&"move_up")
		await frames(60)
		Input.action_release(&"move_up")
		expect(footprint.collision_layer == 0 and arthur.position.y < actor.position.y, "Hidden " + character + " does not leave an invisible blocker")
		actor.show()
		expect(footprint.collision_layer != 0, "Showing " + character + " restores its authored footprint")
		actor.blocks_exploration = false
		expect(footprint.collision_layer == 0, "Presentation-only " + character + " can disable physical blocking")
		actor.queue_free()
		arthur.queue_free()
		await process_frame
	await check_production()
	if not failed:
		print("PASS: START has no focus rectangle; Ker/Scar/Haze/Thrantis stop running/hopping from all sides, hidden actors do not block, production navigation/encounters stay reachable and combat views remain nonphysical.")
	quit(1 if failed else 0)

func check_production() -> void:
	var game = load("res://scenes/connected_demo.tscn").instantiate()
	root.add_child(game)
	finish_dialogue(game)
	var world: ContinuousWorld = game.get_node("Exploration")
	var arthur = world.get_node("Arthur")
	for entry in [["Cave/Ker", Vector2.LEFT, &"move_right"], ["WheatMaze/Scar", Vector2.DOWN, &"move_up"], ["WheatField/Haze", Vector2.LEFT, &"move_right"], ["Village/Thrantis", Vector2.DOWN, &"move_up"]]:
		var path: String = entry[0]
		var actor: Node2D = world.get_node(path)
		var footprint: StaticBody2D = actor.get_node("Footprint")
		expect(not world.is_walkable(actor.global_position) and world._navigation.is_point_solid(world._cell(actor.global_position)), "Production navigation excludes " + path + "'s occupied ground")
		var approach: Vector2 = actor.global_position + entry[1] * 75
		arthur.global_position = approach
		arthur.velocity = Vector2.ZERO
		await frames(2)
		Input.action_press(entry[2])
		Input.action_press(&"run")
		await frames(24)
		expect((arthur.global_position - actor.global_position).dot(entry[1]) > 0.0 and hits_body(arthur, footprint), "The actual production controller cannot cross " + path)
		Input.action_release(entry[2])
		Input.action_release(&"run")
		arthur.velocity = Vector2.ZERO
		await frames(8)
		expect(world.is_walkable(arthur.global_position) and arthur.global_position.distance_to(actor.global_position) < 75, "Arthur can stand naturally beside " + path)
		await capture(actor.name.to_lower() + "-solid-footprint")
		if actor.name == &"Ker":
			continue
		expect(game.interact(), "Collision still allows E to challenge " + actor.name)
		finish_dialogue(game)
		var battle = game.get_node("UI/Battle")
		expect(battle.get_node("Arena/Fighters/Scar/View/Footprint").collision_layer == 0, "Combat " + actor.name + " does not add world-physics blockers")
		expect(game.return_from_battle(), "Return from " + actor.name + " remains available")
		finish_dialogue(game)
	game.queue_free()
	await process_frame

func hits_body(arthur: CharacterBody2D, body: StaticBody2D) -> bool:
	for index in range(arthur.get_slide_collision_count()):
		if arthur.get_slide_collision(index).get_collider() == body:
			return true
	return false

func finish_dialogue(game: Node) -> void:
	for page in range(80):
		if game.get_demo_state().mode != &"dialogue":
			return
		game.advance_dialogue()

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
