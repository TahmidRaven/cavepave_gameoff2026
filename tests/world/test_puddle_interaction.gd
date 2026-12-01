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
	# Find the real painted dry-rock/purple-water edge, not a synthetic Area2D.
	for cell in world._floor:
		var center := (Vector2(cell) + Vector2.ONE * 0.5) * 50
		if not world.is_walkable(center) or world.is_puddle(center):
			continue
		for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if world.is_puddle(center + axis * 20) and world.is_walkable(center + axis * 20):
				start = center
				direction = axis
				break
		if direction != Vector2.ZERO:
			break
	expect(direction != Vector2.ZERO, "An authored shallow puddle has a walk-in edge")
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
	for tick in range(30):
		await frames(1)
		if world.is_puddle(arthur.global_position):
			break
	Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	var entry := arthur.global_position
	Input.action_press(action)
	for tick in range(22):
		if not world.is_puddle(arthur.global_position + direction * 10) or not world.is_walkable(arthur.global_position + direction * 10):
			break
		await frames(1)
	Input.action_release(action)
	arthur.velocity = Vector2.ZERO
	await frames(15)
	expect(world.is_puddle(arthur.global_position) and world.is_walkable(arthur.global_position), "Actual movement enters painted purple water without snapping to dry ground")
	expect(arthur.global_position.distance_to(entry) > 30, "Arthur can keep walking into the pool interior, not merely touch its edge")
	expect(demo.get_demo_state().mode == &"exploration" and arthur.is_physics_processing() and not demo.has_node("UI/PuddleDeath"), "Standing in a puddle never kills, freezes or opens Retry")
	expect(world._puddle_contact_active and is_equal_approx(world._puddle_contact_strength, 1.0), "Grounded contact activates the player-centered shader")
	var surface: ShaderMaterial
	for material in world._surface_materials:
		if material.shader.resource_path.ends_with("puddle_surface.gdshader"):
			surface = material
	expect(surface != null and surface.get_shader_parameter("player_contact") > 0.9 and surface.get_shader_parameter("player_position") == arthur.global_position, "The puddle material follows Arthur's feet")
	await frames(80)
	expect(demo.get_demo_state().mode == &"exploration", "Remaining in a puddle is safe, not delayed damage")
	await capture(demo, "puddle-player-ripples")
	var time := world._surface_time
	var strength := world._puddle_contact_strength
	var position := arthur.global_position
	demo.set_menu_suspended(true)
	await frames(15)
	expect(world._surface_time == time and world._puddle_contact_strength == strength and arthur.global_position == position, "Menu pause freezes the player and contact shader together")
	demo.set_menu_suspended(false)
	await frames(4)
	expect(world._surface_time > time and demo.get_demo_state().mode == &"exploration", "Resume continues puddle animation without a death/respawn transition")
	arthur.start_jump()
	await frames(15)
	expect(arthur.is_airborne and not world._puddle_contact_active and world._puddle_contact_strength < 0.05, "Hopping above a puddle temporarily fades ground contact, without killing")
	await frames(45)
	expect(not arthur.is_airborne and world._puddle_contact_strength > 0.9, "Landing safely restores the contact shader")
	var reverse: StringName = {&"move_left": &"move_right", &"move_right": &"move_left", &"move_up": &"move_down", &"move_down": &"move_up"}[action]
	Input.action_press(reverse)
	for tick in range(40):
		await frames(1)
		if not world.is_puddle(arthur.global_position):
			break
	Input.action_release(reverse)
	arthur.velocity = Vector2.ZERO
	await frames(15)
	expect(not world.is_puddle(arthur.global_position) and world.is_walkable(arthur.global_position) and not world._puddle_contact_active and world._puddle_contact_strength < 0.05, "Walking out fades contact completely, without trapping Arthur")
	expect(not world.is_puddle(Vector2(1525, 3675)) and not world.is_walkable(Vector2(1525, 3675)), "Shoreline deep water stays blocked and is not treated as a shallow purple puddle")
	await capture(demo, "puddle-dry-ground")
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: Safe actual-input puddle entry/exit, no death popup, grounded player-following shader, hop/landing, pause/resume and unchanged deep-water blocking.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func capture(demo: Node, label: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	demo.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
	demo.process_mode = Node.PROCESS_MODE_INHERIT

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
