extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.loadout = arena.loadout.duplicate()
	arena.loadout.shuffle_freeze_seconds = 0.0
	arena.loadout.cards.assign([load("res://resources/combat/spells/resolve.tres"), load("res://resources/combat/spells/echo_burst.tres")])
	var scar = arena.get_node("Fighters/Scar")
	scar.stats = scar.stats.duplicate()
	scar.stats.max_hp = 1000
	root.add_child(arena)
	await process_frame
	arena.start()
	await cast_named(arena, &"resolve")
	expect(arena.get_state().get("spell_power", -1) == 2, "Resolve grants spell power on cast, not on shuffle")
	await cast_named(arena, &"echo_burst")
	await frames(60)
	expect(arena.get_state().scar_hp == 986,
		"The second spell fires two travelling burst shots, each dealing 5 plus 2 spell power")
	arena.start()
	expect(arena.get_state().get("spell_power", -1) == 0 and arena.get_state().deck.casts == 0,
		"Retry clears battle-long power and spell count")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.loadout = arena.loadout.duplicate()
	arena.loadout.cards.assign([load("res://resources/combat/spells/sky_spark.tres"), load("res://resources/combat/spells/mend.tres")])
	arena.loadout.shuffle_freeze_seconds = 0.0
	arena.get_node("Fighters/Scar").spawn_cell = Vector2i(5, 2)
	arena.get_node("Fighters/Scar").stats = arena.get_node("Fighters/Scar").stats.duplicate()
	arena.get_node("Fighters/Scar").stats.max_hp = 1000
	root.add_child(arena)
	await process_frame
	arena.start()
	var board = arena.get_node("Board")
	expect(board.aim_cells == [Vector2i(5, 2)], "A loaded tile strike previews its exact four-tile forward target")
	Input.action_press(&"combat_up")
	await frames(2)
	Input.action_release(&"combat_up")
	await frames(2)
	expect(board.aim_cells == [Vector2i(5, 1)], "The targeting reticle follows Arthur's current row, not Scar")
	Input.action_press(&"combat_down")
	await frames(2)
	Input.action_release(&"combat_down")
	await frames(2)
	await cast_named(arena, &"sky_spark")
	expect(arena.get_state().scar_hp == 950, "Sky Spark strikes exactly four tiles forward, not the nearest target")
	expect(board.aim_cells.is_empty(), "A consumed strike removes its targeting reticle")
	await cast_named(arena, &"mend")
	expect(arena.get_state().arthur_hp == 600, "Mend cannot heal beyond maximum HP")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.loadout = arena.loadout.duplicate()
	var shield = load("res://resources/combat/spells/bark_guard.tres")
	arena.loadout.cards.assign([shield, shield])
	arena.loadout.shuffle_freeze_seconds = 1.0
	root.add_child(arena)
	await process_frame
	arena.start()
	await cast_named(arena, &"bark_guard")
	expect(arena.get_state().get("shield", -1) == 30, "A shield spell grants authored protection")
	Input.action_press(&"combat_fire")
	await frames(2)
	Input.action_release(&"combat_fire")
	Input.action_press(&"combat_shuffle")
	await frames(2)
	Input.action_release(&"combat_shuffle")
	var frozen: Dictionary = arena.get_state()
	expect(frozen.get("shield", -1) == 18, "Shuffle removes 40 percent of shield")
	Input.action_press(&"combat_up")
	await frames(30)
	Input.action_release(&"combat_up")
	var during: Dictionary = arena.get_state()
	expect(during.deck.shuffle_remaining == frozen.deck.shuffle_remaining and during.deck.mana == frozen.deck.mana,
		"The explicit shuffle artifact stops mana and reload time")
	expect(during.projectiles == frozen.projectiles and during.arthur.y == 0,
		"Artifact time-stop freezes travelling shots, not player movement")
	await frames(40)
	expect(arena.get_state().deck.shuffle_remaining < frozen.deck.shuffle_remaining,
		"World time resumes when the artifact expires")
	arena.start()
	expect(arena.get_state().get("shield", -1) == 0 and arena.get_state().get("chrono_remaining", -1) == 0,
		"Retry removes shield and artifact time-stop")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Spell power and accumulating burst through real hand/input/projectiles.")
	quit(1 if failed else 0)

func cast_named(arena, id: StringName) -> void:
	var hand: Array = arena.get_state().deck.hand
	for slot in range(hand.size()):
		if hand[slot].get("id", &"") == id:
			Input.action_press(&"cast_left" if slot == 0 else &"cast_right")
			await frames(2)
			Input.action_release(&"cast_left" if slot == 0 else &"cast_right")
			await frames(2)
			return
	expect(false, "The authored fixture contains the requested spell")

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
