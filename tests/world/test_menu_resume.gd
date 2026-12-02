extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	await frames(2)
	await click(screen.find_child("PlayButton", true, false))
	var game = screen.get_node("Game").get_child(0)
	send_key(KEY_ESCAPE)
	await frames(2)
	expect(screen.get_menu_state().view == &"main", "Escape opens the main menu from the actual game's dialogue")
	if screen.get_menu_state().view != &"main":
		screen.queue_free()
		await process_frame
		quit(1)
		return
	var resume: Button = screen.find_child("ResumeButton", true, false)
	var credits: Button = screen.find_child("CreditsButton", true, false)
	expect(resume != null and resume.is_visible_in_tree() and resume.has_focus(), "In-game menu offers and focuses Resume, not another Play")
	expect(not screen.find_child("PlayButton", true, false).is_visible_in_tree(), "The menu cannot restart an existing game through Play")
	var frozen: Dictionary = game.get_demo_state()
	expect(frozen.get("menu_suspended", false) and game.get_node("Music").stream_paused and screen.get_node("Music").playing,
		"Menu freezes the game and hands audio to the existing title track without overlap")
	expect(not game.get_node("Exploration").visible and not game.get_node("UI").visible, "Paused game visuals cannot show through the main-screen backdrop")
	send_key(KEY_E)
	await frames(70)
	expect(game.get_demo_state() == frozen, "Dialogue typewriter, actors and game state stay frozen while the menu is open")
	await capture("01-dialogue-menu")
	await click(credits)
	await frames(30)
	expect(screen.get_menu_state().view == &"credits" and game.get_demo_state() == frozen, "Credits works in-game without advancing or replacing the game")
	send_key(KEY_ESCAPE)
	await frames(2)
	expect(screen.get_menu_state().view == &"main" and game.get_demo_state() == frozen, "Escape backs out of Credits before resuming play")
	send_key(KEY_M)
	expect(game.get_demo_state().music.muted and screen.get_menu_state().muted, "Menu mute updates the paused game's audio choice")
	await click(resume)
	expect(screen.get_menu_state().view == &"game" and not game.get_demo_state().menu_suspended and not screen.get_node("Music").playing and not game.get_node("Music").stream_paused,
		"Resume restores the same game and its audio, with menu music stopped")
	expect(screen.get_node("Game").get_child(0) == game, "Resume never creates a new game instance")
	expect(game.get_node("Exploration").visible and game.get_node("UI").visible, "Resume restores the original game visuals")
	finish_dialogue(game)
	await walk_to(game, game.get_node("Exploration/Forest/Arrival").global_position)
	var position: Vector2 = game.get_demo_state().arthur_position
	send_key(KEY_ESCAPE)
	await frames(2)
	var stopped: Dictionary = game.get_demo_state()
	await frames(40)
	expect(screen.get_menu_state().view == &"main" and game.get_demo_state() == stopped, "Escape also freezes exploration in place")
	send_key(KEY_SPACE)
	await frames(8)
	expect(screen.get_menu_state().view == &"game" and game.get_demo_state().arthur_position == position and not game.get_node("Exploration/Arthur").is_airborne,
		"Keyboard Resume preserves position without leaking Space into a jump (view %s, position %s -> %s, airborne %s)" % [screen.get_menu_state().view, position, game.get_demo_state().arthur_position, game.get_node("Exploration/Arthur").is_airborne])
	# Menu coverage needs access to Scar; real progression is tested separately.
	game.record_encounter_result(&"thrantis", &"victory")
	await walk_to(game, game.get_node("Exploration/WheatMaze/Scar").global_position + Vector2(0, 90))
	expect(game.get_demo_state().zone == &"wheatmaze", "Walking between scene instances reaches Scar's authored maze chamber after resuming")
	expect(game.interact(), "Scar still opens the actual encounter dialogue")
	finish_dialogue(game)
	press_key(KEY_L, true)
	await frames(2)
	send_key(KEY_ESCAPE)
	await frames(2)
	var battle: Dictionary = game.get_demo_state()
	expect(screen.get_menu_state().view == &"main" and battle.battle.suspended, "In full-game combat, Escape opens the main menu and suspends the arena")
	root.focus_exited.emit()
	game.get_node("UI/Battle/FocusGuard").notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(resume.has_focus(), "Window focus loss cannot steal focus for the covered standalone battle Resume button")
	await click(credits)
	root.focus_exited.emit()
	expect(screen.find_child("BackButton", true, false).has_focus(), "Credits keeps its Back focus when the paused game receives focus loss")
	send_key(KEY_ESCAPE)
	await frames(2)
	press_key(KEY_D, true)
	await frames(70)
	expect(game.get_demo_state() == battle, "Menu freezes live projectiles, enemy clocks, HP, deck and movement")
	await capture("02-combat-menu")
	var old_shots := 0
	for shot: Dictionary in battle.battle.projectiles:
		if shot.team == 0:
			old_shots += 1
	var damage: int = game.get_node("UI/Battle/Arena/Fighters/Arthur").stats.shot_damage
	await click(resume)
	await frames(30)
	var resumed: Dictionary = game.get_demo_state()
	expect(resumed.battle.arthur == battle.battle.arthur and resumed.battle.scar_hp >= battle.battle.scar_hp - old_shots * damage,
		"Resume blocks transition-held D/L until release instead of moving or auto-firing")
	press_key(KEY_D, false)
	press_key(KEY_L, false)
	await frames(2)
	press_key(KEY_L, true)
	await frames(30)
	press_key(KEY_L, false)
	var fired := false
	for shot: Dictionary in game.get_demo_state().battle.projectiles:
		if shot.team == 0:
			fired = true
	expect(fired and game.get_demo_state().battle.deck.shuffles == 0,
		"Fresh L fires normally after release, without a shuffle or encounter reset")
	await capture("03-resumed-combat")
	send_key(KEY_ESCAPE)
	await frames(2)
	send_key(KEY_SPACE)
	await frames(8)
	expect(screen.get_menu_state().view == &"game" and game.get_demo_state().battle.deck.shuffles == 0,
		"Space used for keyboard Resume cannot leak into a combat shuffle")
	press_key(KEY_SPACE, true)
	await frames(2)
	press_key(KEY_SPACE, false)
	expect(game.get_demo_state().battle.deck.shuffles == 1,
		"A fresh Space shuffles normally once gameplay resumes")
	screen.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Escape menu/credits/resume across dialogue, exploration and actual combat, with preserved state/audio/input gating.")
	quit(1 if failed else 0)

func finish_dialogue(game) -> void:
	for step in range(64):
		if game.get_demo_state().mode != &"dialogue":
			return
		game.advance_dialogue()

func walk_to(game, target: Vector2) -> void:
	var world: ContinuousWorld = game.get_node("Exploration")
	var arthur: CharacterBody2D = world.get_node("Arthur")
	for point in world.path_between(arthur.global_position, target):
		for frame in range(150):
			var difference := point - arthur.global_position
			if difference.length() < 6:
				break
			var direction := difference.normalized() * minf(1, difference.length() / 24)
			for item in [[&"move_right", direction.x], [&"move_left", -direction.x], [&"move_down", direction.y], [&"move_up", -direction.y]]:
				if item[1] > 0:
					Input.action_press(item[0], item[1])
				else:
					Input.action_release(item[0])
			Input.action_press(&"run")
			await physics_frame
	for action in [&"move_right", &"move_left", &"move_down", &"move_up", &"run"]:
		Input.action_release(action)
	await frames(12)
	expect(arthur.global_position.distance_to(target) < 25, "Actual input reaches the connected-world landmark " + str(target))

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
	await frames(2)

func press_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func send_key(key: Key) -> void:
	press_key(key, true)
	press_key(key, false)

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
