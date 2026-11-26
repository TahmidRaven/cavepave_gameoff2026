extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	var wave = arena.patterns[0].duplicate()
	wave.shape = 2
	wave.warning_seconds = 0.7
	arena.patterns.assign([wave])
	root.add_child(arena)
	await process_frame
	arena.start()
	expect(arena.get_state().warning.kind == &"horizontal_wave", "The authored wave announces a multi-row attack")
	await frames(45)
	var shots: Array = arena.get_state().projectiles
	expect(shots.size() == 2, "A wave launches two travelling shots, not an instantaneous row hit")
	if shots.size() == 2:
		expect(shots[0].direction == Vector2i.LEFT and shots[0].position.y != shots[1].position.y,
			"The horizontal wave travels across distinct rows toward Arthur's side")
	var hp: int = arena.get_state().arthur_hp
	Input.action_press(&"combat_up")
	await frames(30)
	Input.action_release(&"combat_up")
	expect(arena.get_state().arthur_hp == hp, "Stepping out of the warned rows dodges the travelling wave")
	arena.queue_free()
	await process_frame
	var vertical_path := "res://resources/combat/scar_vertical.tres"
	expect(ResourceLoader.exists(vertical_path), "The replacement includes an editable vertical-sword pattern")
	if ResourceLoader.exists(vertical_path):
		arena = load("res://scenes/combat/arena.tscn").instantiate()
		arena.patterns.assign([load(vertical_path)])
		root.add_child(arena)
		await process_frame
		arena.start()
		expect(arena.get_state().warning.kind == &"vertical_swords", "Vertical attacks warn whole columns before launch")
		await frames(45)
		shots = arena.get_state().projectiles
		expect(shots.size() == 2, "Alternating allied columns receive projectiles from the top and bottom")
		for shot: Dictionary in shots:
			expect(shot.direction.x == 0 and absi(shot.direction.y) == 1, "Vertical shots travel on their authored cardinal axis")
		arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(1, 0)
		arena.loadout = arena.loadout.duplicate()
		arena.loadout.shuffle_freeze_seconds = 1.0
		arena.start()
		await frames(45)
		Input.action_press(&"combat_shuffle")
		await frames(2)
		Input.action_release(&"combat_shuffle")
		var frozen_shots: Array = arena.get_state().projectiles
		Input.action_press(&"combat_left")
		await frames(10)
		Input.action_release(&"combat_left")
		expect(arena.get_state().arthur == Vector2i(0, 0) and arena.get_state().arthur_hp == 600 and arena.get_state().projectiles == frozen_shots,
			"Walking onto a frozen hostile shot neither damages Arthur nor consumes the shot during artifact time-stop")
		arena.queue_free()
		await process_frame
	var bombs_path := "res://resources/combat/scar_bombs.tres"
	expect(ResourceLoader.exists(bombs_path), "The replacement includes authored chain-reaction bombs")
	if ResourceLoader.exists(bombs_path):
		arena = load("res://scenes/combat/arena.tscn").instantiate()
		arena.patterns.assign([load(bombs_path)])
		root.add_child(arena)
		await process_frame
		arena.start()
		await frames(45)
		expect(arena.get_state().bombs.size() == 4, "Scar plants neutral destructible bombs on the two outside allied rows")
		Input.action_press(&"combat_up")
		await frames(15)
		Input.action_release(&"combat_up")
		Input.action_press(&"combat_right")
		await frames(8)
		Input.action_release(&"combat_right")
		expect(arena.get_state().arthur == Vector2i(1, 0), "Bomb structures occupy their tiles and block movement")
		await frames(26)
		var saw_explosion := false
		for effect in arena.get_node("Effects/World").get_children():
			if effect is AnimatedSprite2D and effect.animation == &"explosion":
				saw_explosion = true
		expect(saw_explosion, "A real bomb detonation plays the imported pixel explosion")
		await capture("bomb-explosion")
		await frames(84)
		expect(arena.get_state().bombs.is_empty(), "Detonating one bomb sends cardinal shots that chain through the others")
		arena.start()
		expect(arena.get_state().bombs.is_empty() and arena.get_state().projectiles.is_empty(), "Retry removes bomb structures and every chain projectile")
		arena.queue_free()
		await process_frame
	if not failed:
		print("PASS: Multi-row travelling wave and real-input dodge.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))
