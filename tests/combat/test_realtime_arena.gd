extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.start()
	expect(arena.get_state().arthur == Vector2i(1, 2), "The authored encounter places Arthur on his approved spawn")
	Input.action_press(&"move_right")
	await frames(23)
	Input.action_release(&"move_right")
	expect(arena.get_state().arthur == Vector2i(3, 2), "Holding movement repeats steps but cannot enter enemy territory")
	Input.action_press(&"move_up")
	await frames(23)
	Input.action_release(&"move_up")
	expect(arena.get_state().arthur == Vector2i(3, 0), "Movement remains available without spending an action")
	arena.start()
	Input.action_press(&"combat_fire")
	await frames(2)
	Input.action_release(&"combat_fire")
	expect(arena.get_state().scar_hp == 160, "A basic shot has travel time rather than instant damage")
	Input.action_press(&"move_up")
	await frames(42)
	Input.action_release(&"move_up")
	expect(arena.get_state().arthur.y == 0 and arena.get_state().scar_hp == 158,
		"Arthur moves freely while his straight projectile hits once on its original row")
	await frames(24)
	expect(arena.get_state().scar_hp == 158, "A projectile cannot repeatedly damage its target")
	arena.start()
	Input.action_press(&"combat_fire")
	Input.action_press(&"move_right")
	await frames(80)
	Input.action_release(&"combat_fire")
	Input.action_release(&"move_right")
	expect(arena.get_state().arthur == Vector2i(3, 2) and arena.get_state().scar_hp <= 154,
		"Holding fire repeats without consuming movement or ammunition")
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(0, 2)
	arena.start()
	Input.action_press(&"combat_fire")
	await frames(2)
	Input.action_release(&"combat_fire")
	Input.action_press(&"shift_left")
	await frames(2)
	Input.action_release(&"shift_left")
	var shifted: Dictionary = arena.get_state()
	expect(shifted.arthur == Vector2i(7, 2) and shifted.scar == Vector2i(5, 2),
		"Shift wraps Arthur and carries Scar on the same row")
	expect(shifted.territory[23] == 0 and shifted.territory[19] == 1,
		"Row ownership travels with the tiles; other rows are unchanged")
	expect(shifted.projectiles[0].position.x < 1.0 and shifted.projectiles[0].direction == 1,
		"A flying shot keeps its world path instead of wrapping with fighters")
	Input.action_press(&"shift_right")
	await frames(2)
	Input.action_release(&"shift_right")
	expect(arena.get_state().arthur == Vector2i(7, 2), "Both Shift directions share one cooldown")
	Input.action_press(&"combat_fire")
	await frames(50)
	Input.action_release(&"combat_fire")
	expect(arena.get_state().facing == -1 and arena.get_state().scar_hp <= 158,
		"Firing automatically faces Scar after wrapping behind him")
	await frames(50)
	Input.action_press(&"shift_right")
	await frames(2)
	Input.action_release(&"shift_right")
	expect(arena.get_state().arthur == Vector2i(0, 2), "Shift becomes available again on its realtime cooldown")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Realtime arena movement through real scene/input.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
