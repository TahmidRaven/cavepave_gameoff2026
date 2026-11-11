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
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(0, 1)
	arena.get_node("Fighters/Scar").spawn_cell = Vector2i(4, 1)
	arena.get_node("Fighters/Scar").stats = arena.get_node("Fighters/Scar").stats.duplicate()
	arena.get_node("Fighters/Scar").stats.max_hp = 12
	root.add_child(arena)
	await process_frame
	expect(arena.start(), "A supported Inspector-authored board/stat variation starts without code changes")
	var state: Dictionary = arena.get_state()
	expect(state.columns == 6 and state.rows == 3 and state.deck.hand.size() == 2 and state.scar_hp == 12,
		"Board dimensions, spell hand, spawn positions, and stats follow the authored configuration")
	Input.action_press(&"combat_fire")
	for frame in range(35):
		await physics_frame
	Input.action_release(&"combat_fire")
	expect(arena.get_state().scar_hp < 12, "Projectile/actor placement works on the configured board")
	arena.stop()
	arena.get_node("Fighters/Scar").spawn_cell = Vector2i(99, 1)
	expect(not arena.start(), "An invalid authored spawn is rejected rather than indexing outside the arena")
	arena.get_node("Fighters/Scar").spawn_cell = Vector2i(4, 1)
	arena.projectile_scene = load("res://scenes/characters/scar.tscn")
	expect(not arena.start(), "An unrelated packed scene cannot be accepted as a combat projectile")
	arena.projectile_scene = load("res://scenes/combat/projectile.tscn")
	var invalid = arena.patterns[0].duplicate()
	invalid.shape = 999
	arena.patterns.assign([invalid])
	expect(not arena.start(), "An unknown authored attack shape is rejected with diagnostics, not a runtime indexing error")
	arena.queue_free()
	await process_frame
	var battle = load("res://scenes/combat/battle.tscn").instantiate()
	expect(battle.find_child("LeftSpell", true, false) != null and battle.find_child("RightSpell", true, false) != null,
		"Both loaded spell cards are authored HUD controls, not script-generated UI")
	for label in battle.find_children("*", "Label", true, false):
		expect(label.get_theme_font_size("font_size") % 16 == 0, "All combat labels retain the documented m5x7 native-grid sizes")
	battle.get_node("Arena/Fighters/Arthur").stats = null
	root.add_child(battle)
	await process_frame
	expect(battle.start_battle() == false, "The battle screen propagates an invalid encounter rather than pretending to run")
	expect(battle.get_node("Menu").visible and battle.get_node("Menu/Panel/Column/MenuDescription").text.contains("Arthur"),
		"A rejected encounter shows actionable configuration diagnostics instead of a broken HUD")
	battle.queue_free()
	await process_frame
	if not failed:
		print("PASS: Editor-authored sprites/dialogue, configurable arena, stats, and validation.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
