extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.layout = arena.layout.duplicate()
	arena.layout.cracked_cells.assign([Vector2i(1, 2)])
	arena.layout.broken_cells.assign([Vector2i(4, 1)])
	arena.loadout = arena.loadout.duplicate()
	# Exercise the optional authored artifact explicitly; production no longer has it.
	arena.loadout.shuffle_freeze_seconds = 1.0
	arena.loadout.cards.assign([load("res://resources/combat/spells/resolve.tres"),
		load("res://resources/combat/spells/bark_guard.tres"), load("res://resources/combat/spells/mend.tres")])
	root.add_child(arena)
	await process_frame
	arena.start()
	var board = arena.get_node("Board")
	var has_tiles: bool = "intact_texture" in board and "cracked_texture" in board and "broken_texture" in board
	expect(has_tiles, "The authored board uses editable pixel textures for intact, cracked and broken terrain")
	if has_tiles:
		expect(board.intact_texture is Texture2D and board.cracked_texture is Texture2D and board.broken_texture is Texture2D,
			"All three terrain states have imported textures, not missing-resource fallbacks")
		expect(board.intact_texture != board.cracked_texture and board.cracked_texture != board.broken_texture,
			"Damaged and broken tiles have distinct visual assets")
	var effects = arena.get_node_or_null("Effects")
	expect(effects != null, "The arena has an authored pixel VFX scene, not only a fighter color flash")
	if effects != null:
		Input.action_press(&"combat_fire")
		await frames(2)
		Input.action_release(&"combat_fire")
		await frames(22)
		var world: Node2D = effects.get_node("World")
		var casting: Node2D = effects.get_node("Casting")
		expect(world.get_child_count() == 1, "A real weapon impact spawns one pixel animation")
		await capture("01-weapon-impact")
		if world.get_child_count() > 0:
			var effect: AnimatedSprite2D = world.get_child(0)
			var frame := effect.frame
			arena.set_suspended(true)
			await frames(25)
			expect(effect.frame == frame, "Pause freezes the active pixel animation along with combat")
			arena.set_suspended(false)
		await frames(30)
		expect(world.get_child_count() == 0, "Completed VFX free themselves without accumulating nodes")
		Input.action_press(&"combat_fire")
		await frames(2)
		Input.action_release(&"combat_fire")
		await frames(22)
		Input.action_press(&"cast_left")
		await frames(2)
		Input.action_release(&"cast_left")
		await frames(2)
		expect(casting.get_child_count() > 0, "A real spell cast has visible pixel feedback")
		expect(world.get_child_count() > 0, "A world impact is still active before testing shuffle freeze")
		Input.action_press(&"combat_shuffle")
		await frames(2)
		Input.action_release(&"combat_shuffle")
		expect(world.get_child_count() > 0, "Shuffle preserves the active impact for the freeze assertion")
		if world.get_child_count() > 0:
			var effect: AnimatedSprite2D = world.get_child(0)
			var frame := effect.frame
			await frames(25)
			expect(is_instance_valid(effect) and effect.frame == frame,
				"Shuffle charm freezes world impact animations")
			expect(casting.get_child_count() == 0, "Shuffle charm does not freeze player casting feedback")
		arena.start()
		expect(world.get_child_count() == 0 and casting.get_child_count() == 0, "Retry clears both VFX layers")
		Input.action_press(&"combat_up")
		await frames(3)
		Input.action_release(&"combat_up")
		expect(arena.get_state().broken.has(Vector2i(1, 2)) and world.get_child_count() > 0,
			"Leaving a cracked tile produces pixel break feedback on its original cell")
		await capture("02-broken-floor")
		var spark_frames: SpriteFrames = world.get_child(0).sprite_frames
		expect(spark_frames.get_frame_count(&"spark") == 9 and not spark_frames.get_animation_loop(&"spark"),
			"Imported spark keeps all nine ordered frames and is nonlooping")
		effects.max_active = 4
		for index in range(12):
			effects.spark(Vector2(100 + index * 10, 100), Color.WHITE, 1.0, index % 2 == 0)
		expect(world.get_child_count() + casting.get_child_count() == 4, "The active cap bounds both VFX layers together")
		arena.stop()
		expect(world.get_child_count() + casting.get_child_count() == 0, "Stopping the encounter clears both layers")
		effects.spark_scene = null
		expect(not arena.presentation_errors().is_empty() and arena.start(), "Missing optional VFX are diagnosed without blocking combat")
		effects.spark(Vector2.ZERO, Color.WHITE)
		expect(world.get_child_count() == 0, "Missing optional effects are safely skipped")
		var replacement := AnimatedSprite2D.new()
		replacement.sprite_frames = spark_frames
		replacement.animation = &"spark"
		replacement.speed_scale = 0.0
		var replacement_scene := PackedScene.new()
		replacement_scene.pack(replacement)
		effects.spark_scene = replacement_scene
		expect(not arena.presentation_errors().is_empty(), "Zero effective playback speed is diagnosed")
		effects.spark(Vector2.ZERO, Color.WHITE)
		expect(world.get_child_count() == 0, "Invalid replacement effects cannot leave static nodes behind")
		replacement.speed_scale = 1.0
		replacement_scene = PackedScene.new()
		replacement_scene.pack(replacement)
		effects.spark_scene = replacement_scene
		replacement.free()
		expect(arena.presentation_errors().is_empty(), "A plain native AnimatedSprite2D scene needs no custom cleanup script")
		effects.spark(Vector2.ZERO, Color.WHITE)
		expect(world.get_child_count() == 1, "A valid replacement animation plays through the same presenter")
		await frames(25)
		expect(world.get_child_count() == 0, "The presenter owns completion cleanup even for replacement scenes")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Authored pixel terrain presentation.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))
