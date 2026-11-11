extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# Inspect packed scenes before _ready: these must be authored nodes, not UI or
	# sprites constructed by a controller when the game runs.
	var view = load("res://scenes/characters/battle_arthur.tscn").instantiate()
	expect(not view.find_children("*", "AnimatedSprite2D", true, false).is_empty(),
		"Arthur's actual AnimatedSprite2D is editable in the packed scene")
	view.free()
	var dialogue = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	expect(not dialogue.find_children("*", "RichTextLabel", true, false).is_empty(),
		"Dialogue layout is authored in its scene, not hidden in _ready")
	dialogue.free()
	var demo = load("res://scenes/demo.tscn").instantiate()
	expect(not demo.get_node("UI/HUD").find_children("*", "Label", true, false).is_empty(),
		"The exploration HUD is editable in the demo scene")
	demo.free()
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.layout = arena.layout.duplicate()
	arena.layout.columns = 6
	arena.layout.rows = 3
	arena.layout.friendly_columns = 3
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(0, 1)
	arena.get_node("Fighters/Scar").spawn_cell = Vector2i(4, 1)
	arena.get_node("Fighters/Scar").stats = arena.get_node("Fighters/Scar").stats.duplicate()
	arena.get_node("Fighters/Scar").stats.max_hp = 12
	root.add_child(arena)
	await process_frame
	expect(arena.start(), "A supported Inspector-authored board/stat variation starts without code changes")
	var state: Dictionary = arena.get_state()
	expect(state.columns == 6 and state.rows == 3 and state.territory.size() == 18 and state.scar_hp == 12,
		"Board dimensions, territory, spawn positions, and stats follow the authored configuration")
	Input.action_press(&"combat_fire")
	for frame in range(35):
		await physics_frame
	Input.action_release(&"combat_fire")
	expect(arena.get_state().scar_hp < 12, "Projectile/actor placement works on the configured board")
	arena.stop()
	arena.get_node("Fighters/Scar").spawn_cell = Vector2i(99, 1)
	expect(not arena.start(), "An invalid authored spawn is rejected rather than indexing outside the arena")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Editor-authored sprites/dialogue, configurable arena, stats, and validation.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
