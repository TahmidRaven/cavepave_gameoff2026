extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.start()
	var state: Dictionary = arena.get_state()
	var weapon: FighterStats = arena.get_node("Fighters/Arthur").stats
	var ideal_seconds := ceilf(float(state.scar_max_hp) / weapon.shot_damage) * weapon.fire_interval
	var passed: bool = state.scar_max_hp == 800 and state.arthur_max_hp == 600 and state.arthur_hp == 600 and is_equal_approx(ideal_seconds, 60.0)
	if not passed:
		push_error("FAIL: Arthur should start with 600 HP; Scar stays at 800 HP with a 60s ideal free-weapon budget (got Arthur %d, Scar %d HP / %.1fs)" % [state.arthur_hp, state.scar_max_hp, ideal_seconds])
	arena.queue_free()
	await process_frame
	if passed:
		print("PASS: Authored first-miniboss HP and free-weapon damage budget.")
	quit(0 if passed else 1)
