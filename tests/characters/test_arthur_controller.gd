extends SceneTree

var failed := false
var transitions: Array[Vector2i] = []

func _initialize() -> void:
	call_deferred("run_controller_lifecycle")

func run_controller_lifecycle() -> void:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_steps(2)
	var arthur = main.get_node("Arthur")
	var sprite: AnimatedSprite2D = arthur.get_node("AnimatedSprite2D")
	var shadow: Polygon2D = arthur.get_node("GroundShadow")
	var camera = main.get_node("CoastalRoad/RoadCamera")
	arthur.state_changed.connect(record_transition)
	check_bindings()
	expect(not camera.keyboard_pan_enabled, "Player keys must not also pan the camera")
	expect(arthur.state == arthur.State.IDLE, "Arthur starts idle")
	expect(sprite.animation == &"idle", "Idle animation starts automatically")
	check_animation_ranges(sprite.sprite_frames)
	Input.action_press("run")
	await physics_steps(2)
	expect(arthur.state == arthur.State.IDLE, "Shift alone does not start running")
	Input.action_release("run")

	var start_position: Vector2 = arthur.position
	var camera_position: Vector2 = camera.position
	send_key(KEY_D, true)
	await physics_steps(14)
	expect(arthur.state == arthur.State.WALK, "D enters walk")
	expect(arthur.position.x > start_position.x, "Physical D input moves Arthur right")
	expect(is_equal_approx(arthur.velocity.length(), arthur.walk_speed), "Walking reaches walk speed")
	expect(sprite.animation == &"walk" and sprite.frame > 0, "Walking animation advances")
	expect(camera.position.is_equal_approx(camera_position), "Movement does not pan the camera")
	send_key(KEY_D, false)
	await physics_steps(2)
	Input.action_press("move_right")
	Input.action_press("move_down")
	await physics_steps(14)
	expect(is_equal_approx(arthur.velocity.length(), arthur.walk_speed), "Diagonal movement is normalized")
	expect(arthur.velocity.x > 0 and arthur.velocity.y > 0, "Diagonal input moves on both axes")

	Input.action_press("run")
	await physics_steps(14)
	expect(arthur.state == arthur.State.RUN, "Shift while moving enters run")
	expect(is_equal_approx(arthur.velocity.length(), arthur.run_speed), "Run is faster than walk")
	expect(sprite.animation == &"run", "Run selects its animation")
	expect(sprite.sprite_frames.get_animation_speed(&"run") > sprite.sprite_frames.get_animation_speed(&"walk"), "Run animation is faster")
	Input.action_release("move_right")
	Input.action_release("move_down")
	await physics_steps(14)
	expect(arthur.state == arthur.State.IDLE and arthur.velocity.is_zero_approx(), "Releasing movement brakes to idle")
	Input.action_release("run")
	Input.action_press("move_left")
	await physics_steps(14)
	expect(sprite.flip_h, "Walking left flips Arthur")
	Input.action_release("move_left")
	await physics_steps(14)

	var ground_position: Vector2 = arthur.position
	var collider_position: Vector2 = arthur.get_node("CollisionShape2D").position
	Input.action_press("jump")
	await physics_steps(4)
	expect(arthur.state == arthur.State.JUMP and arthur.is_airborne, "Space enters jump")
	expect(arthur.jump_height > 0 and shadow.visible, "Jump rises above its shadow")
	expect(sprite.position.y < arthur.sprite_rest_position.y, "Jump lifts only the sprite")
	expect(arthur.position.is_equal_approx(ground_position), "Stationary jump keeps its ground position")
	expect(arthur.get_node("CollisionShape2D").position == collider_position, "Feet collider stays grounded")
	Input.action_release("jump")
	await physics_steps(2)
	var airborne_velocity: float = arthur.jump_velocity
	Input.action_press("jump")
	await physics_steps(2)
	expect(arthur.jump_velocity < airborne_velocity, "Pressing Space in the air cannot double jump")
	await physics_steps(50)
	expect(not arthur.is_airborne and arthur.jump_height == 0, "Jump lands")
	expect(arthur.state == arthur.State.IDLE, "Holding Space does not automatically jump again")
	expect(sprite.position == arthur.sprite_rest_position and not shadow.visible, "Landing restores sprite and shadow")
	Input.action_release("jump")

	Input.action_press("move_right")
	Input.action_press("run")
	await physics_steps(14)
	var running_position: Vector2 = arthur.position
	Input.action_press("jump")
	await physics_steps(4)
	expect(arthur.state == arthur.State.JUMP, "Jump takes priority over running")
	expect(arthur.position.x > running_position.x, "Run movement continues during jump")
	Input.action_release("jump")
	await physics_steps(44)
	expect(arthur.state == arthur.State.RUN, "Landing resumes running if keys remain held")
	release_actions()
	await physics_steps(14)

	arthur.position.x = arthur.movement_bounds.end.x - 0.1
	Input.action_press("move_right")
	await physics_steps(14)
	expect(arthur.position.x <= arthur.movement_bounds.end.x, "Arthur stays inside Main's map bounds")
	release_actions()
	await physics_steps(14)
	expect(transitions.has(Vector2i(arthur.State.IDLE, arthur.State.WALK)), "Idle-to-walk emits a transition")
	expect(transitions.has(Vector2i(arthur.State.WALK, arthur.State.RUN)), "Walk-to-run emits a transition")
	expect(transitions.has(Vector2i(arthur.State.RUN, arthur.State.JUMP)), "Run-to-jump emits a transition")
	for transition in transitions:
		expect(transition.x != transition.y, "State signals only fire for actual changes")
	main.queue_free()
	await process_frame
	if not failed:
		print("PASS: Arthur input bindings, idle/walk/run/jump lifecycle, animation playback, diagonal speed, facing, air control, double-jump prevention, landing, bounds, camera input separation, and state signals.")
	quit(1 if failed else 0)

func physics_steps(count: int) -> void:
	for step in range(count):
		await physics_frame
	await process_frame

func record_transition(previous_state: int, current_state: int) -> void:
	transitions.append(Vector2i(previous_state, current_state))

func check_animation_ranges(frames: SpriteFrames) -> void:
	var ranges := {&"idle": Vector2i(0, 5), &"walk": Vector2i(17, 23), &"run": Vector2i(17, 23), &"attack": Vector2i(5, 16)}
	for animation in ranges:
		var bounds: Vector2i = ranges[animation]
		expect(frames.get_frame_count(animation) == bounds.y - bounds.x, "%s frame count" % animation)
		for index in range(frames.get_frame_count(animation)):
			var texture := frames.get_frame_texture(animation, index)
			var expected_path := "res://assets/character_animations/arthur/frames/pixil-frame-%d.png" % (bounds.x + index)
			expect(texture.resource_path == expected_path, "%s frame %d source order" % [animation, index])
			expect(texture.get_size() == Vector2(125, 100), "%s uses the updated canvas" % animation)
		expect(frames.get_animation_loop(animation) == (animation != &"attack"), "%s looping mode" % animation)
	expect(frames.get_frame_count(&"jump") == 1, "Existing jump pose retained")

func expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error("FAIL: " + message)

func send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)

func check_bindings() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"run": [KEY_SHIFT], "jump": [KEY_SPACE]
	}
	for action in bindings:
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			expect(InputMap.event_is_action(event, action), "Input binding: %s / %s" % [action, OS.get_keycode_string(key)])

func release_actions() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "run", "jump"]:
		Input.action_release(action)
