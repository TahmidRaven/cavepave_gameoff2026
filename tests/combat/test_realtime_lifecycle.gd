extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	# A predictable ranged fixture isolates input handoff and simultaneous hits.
	arena.patterns.assign([load("res://resources/combat/scar_charge.tres")])
	# Resource/scene authoring is a public seam: a fast, fragile encounter exercises
	# outcomes without private damage hooks or waiting through production balance.
	var arthur = arena.get_node("Fighters/Arthur")
	var scar = arena.get_node("Fighters/Scar")
	arthur.stats = arthur.stats.duplicate()
	scar.stats = scar.stats.duplicate()
	scar.stats.max_hp = 2
	root.add_child(arena)
	await process_frame
	arena.start()
	Input.action_press(&"combat_fire")
	await frames(45)
	expect(arena.get_state().outcome == &"victory", "Defeating Scar ends the actual running encounter")
	expect(arena.get_state().projectiles.is_empty() and arena.get_state().warning.cells.is_empty(),
		"Victory clears every flying shot and pending warning")
	var won: Dictionary = arena.get_state()
	await frames(90)
	expect(arena.get_state() == won, "No combat damage or cooldown continues after an outcome")
	arena.start()
	await frames(45)
	var player_shots := 0
	for shot: Dictionary in arena.get_state().projectiles:
		if shot.team == 0:
			player_shots += 1
	expect(arena.get_state().scar_hp == 2 and player_shots == 0,
		"Retry clears held fire until release instead of firing into the fresh encounter")
	Input.action_release(&"combat_fire")
	await frames(2)
	Input.action_press(&"combat_fire")
	await frames(2)
	expect(not arena.get_state().projectiles.is_empty(), "A fresh press works normally after retry")
	Input.action_press(&"combat_up")
	arena.set_suspended(true)
	var frozen: Dictionary = arena.get_state()
	await frames(70)
	expect(arena.get_state() == frozen, "Suspension freezes shots, warning timers, cooldowns, and movement together")
	arena.set_suspended(false)
	await frames(3)
	expect(arena.get_state().arthur == frozen.arthur, "Held transition movement is ignored after resume")
	Input.action_release(&"combat_up")
	Input.action_release(&"combat_fire")
	await frames(2)
	Input.action_press(&"combat_up")
	await frames(15)
	Input.action_release(&"combat_up")
	expect(arena.get_state().arthur.y < frozen.arthur.y, "Fresh movement is available after resume")
	arena.start()
	Input.action_press(&"combat_up")
	arena.set_suspended(true)
	arena.set_suspended(false)
	Input.action_press(&"combat_right")
	await frames(2)
	Input.action_release(&"combat_up")
	await frames(12)
	Input.action_press(&"combat_up")
	Input.action_release(&"combat_right")
	await frames(12)
	Input.action_release(&"combat_up")
	expect(arena.get_state().arthur.y < 2,
		"A blocked direction's release is observed even while another direction has priority")
	arthur.stats.max_hp = 2
	arena.start()
	await frames(110)
	expect(arena.get_state().outcome == &"defeat" and arena.get_state().projectiles.is_empty(),
		"Arthur's knockout ends combat and clears hazards")
	var blast = load("res://resources/combat/scar_rain.tres").duplicate()
	blast.warning_seconds = 0.2
	arena.patterns.assign([blast])
	arthur.stats.projectile_speed = 1000.0
	arena.start()
	# The expired warning is observable for one physics handoff before its hit
	# batch. Fire on that same tick; neither kill is allowed to hide the other.
	for frame in range(30):
		if arena.get_state().warning.remaining <= 0.0:
			break
		await physics_frame
	Input.action_press(&"combat_fire")
	await frames(2)
	Input.action_release(&"combat_fire")
	expect(arena.get_state().scar_hp == 0 and arena.get_state().arthur_hp == 0 and arena.get_state().outcome == &"defeat",
		"The whole hit batch resolves before outcomes; simultaneous knockout is defeat")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Realtime victory/defeat, reset, suspension, and input handoff.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
