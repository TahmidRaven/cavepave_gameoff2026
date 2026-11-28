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
	var start := Vector2.ZERO
	var direction := Vector2.ZERO
	# Find a real authored red-ground/purple-puddle edge, not a synthetic Area2D.
	for cell in world._floor:
		var center := (Vector2(cell) + Vector2.ONE * 0.5) * 50
		if not world.is_walkable(center):
			continue
		for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if world.is_lethal_puddle(center + axis * 20):
				start = center
				direction = axis
				break
		if direction != Vector2.ZERO:
			break
	expect(direction != Vector2.ZERO, "A large authored cavern puddle has a walk-in edge")
	if direction == Vector2.ZERO:
		demo.queue_free()
		await process_frame
		quit(1)
		return
	arthur.global_position = start
	arthur.velocity = Vector2.ZERO
	await frames(3)
	var action: StringName = {Vector2.LEFT: &"move_left", Vector2.RIGHT: &"move_right", Vector2.UP: &"move_up", Vector2.DOWN: &"move_down"}[direction]
	Input.action_press(action)
	Input.action_press(&"run")
	Input.action_press(&"jump")
	for tick in range(30):
		await physics_frame
		if demo.get_demo_state().mode == &"puddle_death":
			break
	expect(demo.get_demo_state().mode == &"puddle_death", "Real movement onto purple puddle pixels kills Arthur, even during a hop")
	expect(world.is_lethal_puddle(arthur.global_position), "Death occurs inside the puddle, not on neighboring red ground")
	var popup: Control = demo.get_node("UI/PuddleDeath")
	expect(popup.visible and popup.get_node("Center/Panel/Margin/Rows/Title").text == "YOU DIED", "Death shows a readable popup with Retry")
	var stopped := arthur.global_position
	await frames(15)
	expect(arthur.global_position == stopped and not demo.interact(), "Death freezes exploration and blocks encounters")
	await capture("puddle-death")
	demo.set_menu_suspended(true)
	expect(not demo.retry_puddle(), "The main menu cannot retry a suspended death screen")
	demo.set_menu_suspended(false)
	popup.get_node("Center/Panel/Margin/Rows/Retry").pressed.emit()
	expect(demo.get_demo_state().mode == &"exploration" and not popup.visible, "The actual Retry button restores exploration")
	expect(world.is_walkable(arthur.global_position) and not arthur.is_airborne, "Retry restores safe red ground and resets the hop")
	stopped = arthur.global_position
	await frames(12)
	expect(arthur.global_position == stopped, "Held run/jump/movement cannot instantly kill Arthur again")
	for held in [action, &"run", &"jump"]:
		Input.action_release(held)
	await frames(4)
	expect(arthur.is_physics_processing(), "Releasing the held controls re-enables walking")
	expect(not world.is_lethal_puddle(Vector2(1525, 3675)), "Shoreline water is not a cavern death puddle")
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: Actual-input puddle entry, death popup, frozen controls, menu suspension, Retry safe ground and held-input release gate.")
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
