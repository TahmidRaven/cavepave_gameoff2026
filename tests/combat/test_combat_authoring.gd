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
	var prompt: Label = demo.find_child("InteractionPrompt", true, false)
	expect(prompt != null and prompt.get_parent() == demo.get_node("UI") and demo.get_node_or_null("UI/HUD") == null,
		"Only the authored contextual interaction prompt remains, not the old upper text panel")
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
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(3, 1)
	expect(not arena.start(), "A fighter cannot spawn across the territory boundary")
	arena.get_node("Fighters/Arthur").spawn_cell = Vector2i(0, 1)
	arena.layout.columns = 7
	expect(not arena.start(), "Unequal odd-column split territories are rejected")
	arena.layout.columns = 6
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
	expect(battle.find_child("Guide", true, false) == null and battle.find_child("GuideClock", true, false) == null,
		"The fight no longer carries the extra coaching panel or its timer")
	expect(battle.find_child("LeftDescription", true, false) == null and battle.find_child("RightDescription", true, false) == null,
		"Loaded cards show concise names/costs, not paragraphs under each card")
	var controls: Label = battle.get_node("Footer/Column/Controls")
	expect(controls.text == "WASD move | J / K cast | L fire | Space / R shuffle | Esc menu",
		"The compact control reminder uses the new shoot/shuffle keys")
	expect(controls.text.count("|") == 4, "Pipes separate all five fight-control groups")
	root.add_child(battle)
	await process_frame
	expect(battle.start_battle(), "The compact fight screen starts the authored encounter")
	var status: Label = battle.get_node("Header/Row/DeckStatus")
	expect(status.text.begins_with("MANA") and not status.text.contains("\n"),
		"Fresh combat omits zero-value shield/power and the redundant deck counter")
	var mana: ProgressBar = battle.find_child("ManaBar", true, false)
	var reload_bar: ProgressBar = battle.find_child("ReloadBar", true, false)
	expect(mana != null and mana.value == battle.get_state().deck.mana and not reload_bar.visible,
		"The authored mana meter reflects the current pool without a permanent reload meter")
	expect(battle.get_node("Threat").text == "REAPING ARC", "Attack text is only a short warning name")
	var spell: Label = battle.find_child("LeftSpell", true, false)
	expect(spell.text.begins_with("J  /") and battle.find_child("RightSpell", true, false).text.begins_with("K  /"),
		"The actual loaded spell cards show J and K")
	expect(not spell.tooltip_text.is_empty() and not spell.text.contains("MANA"),
		"Spell details remain available on hover instead of permanent descriptive text")
	await process_frame
	for title: Label in [spell, battle.find_child("RightSpell", true, false)]:
		var motion := InputEventMouseMotion.new()
		motion.position = title.get_global_rect().get_center()
		motion.global_position = motion.position
		root.push_input(motion, true)
		await process_frame
		expect(root.gui_get_hovered_control() == title, "Physical pointer hover reaches each spell label for its native tooltip")
	for frame in range(45):
		await physics_frame
	await capture("spell-tooltip")
	Input.action_press(&"combat_shuffle")
	for frame in range(3):
		await physics_frame
	Input.action_release(&"combat_shuffle")
	await process_frame
	expect(reload_bar.visible and reload_bar.value > 0 and reload_bar.value < 1,
		"Manual shuffle displays actual reload progress while combat keeps running")
	expect(spell.text == "J  /  RELOADING" and battle.find_child("RightSpell", true, false).text == "K  /  RELOADING",
		"Reloading spell cards retain the new J/K key labels")
	battle.get_node("Arena/Fighters/Arthur").stats = null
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

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))
