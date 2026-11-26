extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = await fixture("gale_cleave", Vector2i(1, 2), Vector2i(5, 2))
	await cast_left()
	expect(arena.get_state().scar_hp == 800 and arena.get_state().projectiles.is_empty(),
		"A short slash whiffs at range instead of becoming a homing shot")
	await dispose(arena)
	arena = await fixture("gale_cleave", Vector2i(3, 2), Vector2i(5, 1))
	await cast_left()
	expect(arena.get_state().scar_hp == 710 and arena.get_state().projectiles.is_empty(),
		"The front-position slash hits an adjacent row inside its two-tile, three-row arc")
	expect(arena.get_node("Fighters/Arthur/View/Sprite").animation == &"attack",
		"A slash uses Arthur's supplied melee animation, not the pistol clip")
	expect(arena.get_state().fields[0].kind == &"slash", "The actual attack emits an arc-shaped visual field")
	await capture("01-cleave")
	await frames(25)
	expect(arena.get_state().scar_hp == 710 and arena.get_state().fields.is_empty(),
		"A fading slash is cosmetic and cannot damage again")
	await dispose(arena)
	arena = await fixture("gale_cleave", Vector2i(3, 2), Vector2i(5, 0))
	await cast_left()
	expect(arena.get_state().scar_hp == 800, "A slash misses rows outside its arc")
	await dispose(arena)
	arena = await fixture("starfall", Vector2i(1, 2), Vector2i(5, 2))
	await cast_left()
	var marked: Dictionary = arena.get_state()
	expect(marked.scar_hp == 800 and marked.fields[0].phase == &"windup" and marked.fields[0].cells.size() == 5,
		"Starfall marks a five-tile cross without dealing immediate damage")
	Input.action_press(&"combat_up")
	await frames(12)
	Input.action_release(&"combat_up")
	expect(arena.get_state().fields[0].cells == marked.fields[0].cells,
		"Moving Arthur after casting never moves the delayed blast")
	await capture("02-starfall-mark")
	await frames(30)
	expect(arena.get_state().scar_hp == 725 and arena.get_state().projectiles.is_empty(),
		"The delayed cross detonates on its locked tiles without emitting bullets")
	await dispose(arena)
	arena = await fixture("starfall", Vector2i(1, 2), Vector2i(6, 2), 0.4)
	await cast_left()
	await frames(39)
	expect(arena.get_state().scar == Vector2i(6, 1) and arena.get_state().scar_hp == 800,
		"Scar can dodge out of Starfall before its delayed impact")
	await dispose(arena)
	arena = await fixture("thorn_sigil", Vector2i(1, 2), Vector2i(6, 2), 0.4)
	await cast_left()
	await frames(25)
	expect(arena.get_state().fields[0].phase == &"armed" and arena.get_state().scar_hp == 800,
		"An empty sigil persists, armed, waiting for Scar instead of flying toward him")
	await capture("03-armed-sigil")
	await frames(50)
	var caught: Dictionary = arena.get_state()
	expect(caught.scar == Vector2i(5, 2) and caught.scar_hp == 735 and caught.scar_root_remaining > 1.0,
		"Scar walks onto the sigil, takes one hit and is rooted rather than blocked by an invisible wall")
	await capture("04-rooted-scar")
	await frames(45)
	expect(arena.get_state().scar == caught.scar and arena.get_state().scar_hp == caught.scar_hp,
		"Root holds Scar for a follow-up opening, without repeated trap damage")
	await frames(60)
	expect(arena.get_state().scar != caught.scar and arena.get_state().scar_root_remaining == 0,
		"Scar resumes the patrol after the root expires")
	arena.start()
	expect(arena.get_state().fields.is_empty() and arena.get_state().scar_root_remaining == 0,
		"Retry clears persistent fields and movement status")
	await dispose(arena)
	arena = await fixture("starfall", Vector2i(1, 2), Vector2i(5, 2))
	arena.get_node("Fields").max_impact_visuals = 1
	await cast_left()
	await tap(&"cast_right")
	expect(arena.get_state().fields.size() == 2, "The cosmetic impact cap never cancels two pending blasts")
	await frames(45)
	expect(arena.get_state().scar_hp == 650 and arena.get_state().fields.size() == 1,
		"Both scheduled attacks deal damage, while only the newest spent impact visual is retained")
	await dispose(arena)
	arena = await fixture("thorn_sigil", Vector2i(1, 2), Vector2i(5, 2), 0.65, 0.55)
	await cast_left()
	await frames(60)
	expect(arena.get_state().scar_root_remaining > 0 and arena.get_state().arthur_hp < 600,
		"Root prevents enemy movement but does not stun or cancel a telegraphed attack")
	await dispose(arena)
	arena = await fixture("starfall", Vector2i(1, 2), Vector2i(5, 2), 0.0, 10.0, 1.0)
	await cast_left()
	arena.set_suspended(true)
	var frozen: Dictionary = arena.get_state()
	await frames(30)
	expect(arena.get_state() == frozen, "Pause freezes new windups and visuals with the existing arena")
	arena.set_suspended(false)
	await tap(&"combat_shuffle")
	var stopped: Array = arena.get_state().fields
	await frames(20)
	expect(arena.get_state().fields == stopped and arena.get_state().scar_hp == 800,
		"The optional explicit time-stop freezes delayed damage, not just its drawing")
	await frames(90)
	expect(arena.get_state().scar_hp == 725, "A frozen blast resolves once when world time resumes")
	arena.stop()
	expect(arena.get_state().fields.is_empty(), "Stopping removes every new hazard")
	await dispose(arena)
	arena = await fixture("thorn_sigil", Vector2i(1, 2), Vector2i(7, 0))
	await cast_left()
	await tap(&"cast_right")
	expect(arena.get_state().fields.size() == 1, "Replanting the same sigil replaces it instead of stacking invisible damage")
	await frames(340)
	expect(arena.get_state().fields.is_empty() and arena.get_state().scar_hp == 800,
		"An untriggered trap expires without dealing damage")
	await dispose(arena)
	if not failed:
		print("PASS: Real melee, delayed area damage, persistent rooted traps, pause/freeze and cleanup.")
	quit(1 if failed else 0)

func fixture(id: String, player: Vector2i, enemy: Vector2i, patrol_interval := 0.0, warning_seconds := 10.0, freeze_seconds := 0.0):
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	if patrol_interval > 0:
		var slow = load("res://resources/combat/scar_charge.tres").duplicate()
		slow.warning_seconds = warning_seconds
		arena.patterns.assign([slow])
		arena.get_node("Fighters/Scar").stats = arena.get_node("Fighters/Scar").stats.duplicate()
		arena.get_node("Fighters/Scar").stats.move_interval = patrol_interval
	arena.loadout = arena.loadout.duplicate()
	arena.loadout.shuffle_freeze_seconds = freeze_seconds
	var card = load("res://resources/combat/spells/" + id + ".tres")
	arena.loadout.cards.assign([card, card])
	arena.get_node("Fighters/Arthur").spawn_cell = player
	arena.get_node("Fighters/Scar").spawn_cell = enemy
	root.add_child(arena)
	await process_frame
	expect(arena.start(), "The authored spatial-spell fixture starts")
	return arena

func dispose(arena) -> void:
	arena.queue_free()
	await process_frame

func cast_left() -> void:
	await tap(&"cast_left")

func tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func capture(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
