extends SceneTree

var failed := false

func _initialize() -> void:
	check_frames("arthur/arthur_sprite_frames.tres", "arthur/frames", Vector2(125, 100), {
		&"idle": Vector2i(0, 5), &"walk": Vector2i(17, 23),
		&"run": Vector2i(17, 23), &"attack": Vector2i(5, 16)
	}, [&"attack"])
	check_frames("arthur/arthur_frames_review.tres", "arthur/frames", Vector2(125, 100), {
		&"review": Vector2i(0, 23)
	}, [&"review"])
	check_frames("haze/haze_sprite_frames.tres", "haze/frames", Vector2(100, 100), {
		&"idle": Vector2i(0, 4), &"prep": Vector2i(4, 11)
	}, [&"prep"])
	check_frames("ker/ker_sprite_frames.tres", "ker/idle", Vector2(100, 100), {
		&"idle": Vector2i(0, 4)
	}, [])
	if not failed:
		print("PASS: Arthur, Haze, and Ker resources, frame ranges/order, dimensions, transparency, and loop settings.")
	quit(1 if failed else 0)

func check_frames(resource_file: String, directory: String, size: Vector2, ranges: Dictionary, non_looping: Array) -> void:
	var frames := load("res://assets/character_animations/" + resource_file) as SpriteFrames
	if frames == null:
		expect(false, "Cannot load " + resource_file)
		return
	for animation in ranges:
		if not frames.has_animation(animation):
			expect(false, "%s missing %s" % [resource_file, animation])
			continue
		var bounds: Vector2i = ranges[animation]
		expect(frames.get_frame_count(animation) == bounds.y - bounds.x, "%s / %s frame count" % [resource_file, animation])
		expect(frames.get_animation_loop(animation) == (not non_looping.has(animation)), "%s / %s loop mode" % [resource_file, animation])
		for index in range(frames.get_frame_count(animation)):
			var texture := frames.get_frame_texture(animation, index)
			var expected_path := "res://assets/character_animations/%s/pixil-frame-%d.png" % [directory, bounds.x + index]
			expect(texture.resource_path == expected_path, "%s / %s frame %d source" % [resource_file, animation, index])
			expect(texture.get_size() == size, "Frame dimensions: " + expected_path)
			# The headless rendering stub does not report texture alpha reliably.
			var source_image := texture.get_image()
			expect(source_image != null and source_image.detect_alpha() != Image.ALPHA_NONE, "Frame transparency: " + expected_path)

func expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error("FAIL: " + message)
