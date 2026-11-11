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
	var passed: bool = state.scar_max_hp == 800 and state.arthur_max_hp == 200 and is_equal_approx(ideal_seconds, 60.0)
	if not passed:
		push_error("FAIL: First miniboss should have 800 HP and a 60s ideal free-weapon budget, without changing Arthur's 200 HP (got %d HP / %.1fs)" % [state.scar_max_hp, ideal_seconds])
	arena.queue_free()
	await process_frame
	if passed:
		print("PASS: Authored first-miniboss HP and free-weapon damage budget.")
	quit(0 if passed else 1)
