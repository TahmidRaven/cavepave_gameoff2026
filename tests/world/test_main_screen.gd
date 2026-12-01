extends SceneTree

const MAIN := "res://scenes/ui/main_screen.tscn"
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	expect(ProjectSettings.get_setting("application/run/main_scene") == MAIN,
		"The full game starts at its main screen instead of immediately opening dialogue")
	expect(ResourceLoader.exists(MAIN), "A native authored main screen exists")
	if not ResourceLoader.exists(MAIN):
		quit(1)
		return
	var screen = load(MAIN).instantiate()
	root.add_child(screen)
	await layout()
	expect(screen.get_menu_state().view == &"main" and screen.get_node("Game").get_child_count() == 0,
		"Startup shows the menu without running a hidden game")
	var play: Button = screen.find_child("PlayButton", true, false)
	var credits: Button = screen.find_child("CreditsButton", true, false)
	var back: Button = screen.find_child("BackButton", true, false)
	expect(play.has_focus(), "Keyboard focus begins on Play")
	expect(play.get_theme_stylebox("focus") is StyleBoxEmpty, "Focused START has no rectangular outline")
	var artwork: TextureRect = play.get_node("StartArtwork")
	var hitbox := play.get_global_rect()
	var smallest := 2.0
	var largest := 0.0
	for frame in range(150):
		await process_frame
		smallest = minf(smallest, artwork.scale.x)
		largest = maxf(largest, artwork.scale.x)
		expect(artwork.scale.x >= 0.9 - 0.00001 and artwork.scale.x <= 1.1 + 0.00001 and artwork.scale.x == artwork.scale.y, "START breathes uniformly within 0.9x–1.1x")
		expect(play.get_global_rect() == hitbox and (artwork.get_global_transform() * (artwork.size * 0.5)).is_equal_approx(hitbox.get_center()), "Breathing stays centered without moving or resizing the click target")
	expect(smallest < 0.901 and largest > 1.099, "The live animation reaches both breathing extremes")
	expect(artwork.mouse_filter == Control.MOUSE_FILTER_IGNORE, "START artwork never intercepts the button's mouse input")
	var music: AudioStreamPlayer = screen.get_node("Music")
	var original_stream := music.stream
	expect(music.playing and music.stream is AudioStreamOggVorbis and music.stream.loop,
		"The main screen loops the updated title-music derivative")
	await capture("01-main-screen")
	await click(credits)
	expect(screen.get_menu_state().view == &"credits" and back.has_focus(), "Pointer input opens Credits and focuses Back")
	var hidden_scale := artwork.scale
	for frame in range(12):
		await process_frame
	expect(artwork.scale == hidden_scale, "Hidden START artwork does not animate behind Credits")
	expect(music.playing and music.stream == original_stream, "Credits does not duplicate or restart the title track")
	var body: RichTextLabel = screen.find_child("CreditsBody", true, false)
	var text := body.get_parsed_text()
	for name in ["Steaksubs", "Ziya7", "mergan", "jklmonth", "TahmidRaven", "Kenney", "kurohina", "CptDrunkBear", "Daniel Linssen", "m5x7", "Godot Engine"]:
		expect(text.contains(name), "The visible credits include " + name)
	var roster := ["Steaksubs - Artist", "Ziya7 - Game Design", "mergan - Music", "jklmonth - QA & Programmer", "TahmidRaven - Programmer"]
	var previous := -1
	for entry in roster:
		var at := text.find(entry)
		expect(at > previous, "Team credits preserve the exact user-supplied role and order: " + entry)
		previous = at
	expect(text.get_slice("ONLINE ASSETS & FONT", 0).strip_edges() == "DEVELOPMENT TEAM\n" + "\n".join(roster),
		"The team section contains only the five explicitly supplied people and roles")
	for source in ["roguelike-caves-dungeons-pack", "spark-effect", "pixel-explosion", "managore.itch.io/m5x7", "creativecommons.org/publicdomain/zero/1.0", "godotengine.org/license"]:
		expect(body.text.contains(source), "Credits retain a clickable source/license link for " + source)
	expect(text.contains("CC0") and text.contains("MIT"), "Asset and engine license declarations remain distinct")
	var panel: Control = screen.find_child("CreditsPanel", true, false)
	expect(panel.get_global_rect().encloses(back.get_global_rect()), "Back stays within the credits panel independently of scroll position")
	await capture("02-credits")
	var scroll: ScrollContainer = screen.find_child("CreditsScroll", true, false)
	scroll.grab_focus()
	send_key(KEY_PAGEDOWN)
	await layout()
	expect(scroll.scroll_vertical > 0, "Keyboard Page Down scrolls the source list when focused")
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await layout()
	expect(back.is_visible_in_tree(), "Scrolling the source list never hides Back")
	await capture("03-credit-sources")
	send_key(KEY_M)
	expect(screen.get_menu_state().muted and music.volume_db <= -80.0, "M mutes title music without leaving Credits")
	send_key(KEY_ESCAPE)
	await layout()
	expect(screen.get_menu_state().view == &"main" and credits.has_focus(), "Escape returns from Credits and restores keyboard focus")
	await click(credits)
	await click(back)
	expect(screen.get_menu_state().view == &"main", "The authored Back button also returns to the main screen")
	play.grab_focus()
	send_key(KEY_ENTER)
	await layout()
	expect(screen.get_menu_state().view == &"game" and screen.get_node("Game").get_child_count() == 1,
		"Keyboard Play starts exactly one actual game instance")
	expect(not screen.is_processing(), "The title breathing animation stops once gameplay starts")
	if screen.get_node("Game").get_child_count() != 1:
		screen.queue_free()
		await process_frame
		quit(1)
		return
	var game = screen.get_node("Game").get_child(0)
	expect(game.get_demo_state().mode == &"dialogue" and game.get_node("Exploration/Cave/Ker").is_visible_in_tree(),
		"Play enters the approved Ker opening, not a standalone fight")
	expect(game.get_demo_state().music.muted and game.get_demo_state().music.playing and not music.playing,
		"The menu stops its track and carries mute into the game's original music")
	expect(not screen.play_game() and screen.get_node("Game").get_child_count() == 1, "Duplicate Play activation cannot create a second game")
	send_key(KEY_E)
	await layout()
	expect(game.get_demo_state().dialogue_text == "I'm Ker, I'm rare\nI care for the village", "E still reveals Ker's exact first verse after menu entry")
	await capture("04-play-ker-opening")
	send_key(KEY_E)
	send_key(KEY_E)
	await layout()
	expect(game.get_demo_state().dialogue_text == "Welcome to this passage", "Menu entry also uses the revised second page without the rejected line")
	await capture("05-revised-ker-page")
	screen.queue_free()
	await process_frame
	var invalid = load(MAIN).instantiate()
	invalid.game_scene = null
	root.add_child(invalid)
	await layout()
	expect(not invalid.play_game() and invalid.get_menu_state().view == &"main" and invalid.find_child("MenuStatus", true, false).is_visible_in_tree(),
		"Missing game configuration shows a diagnostic without hiding the menu")
	invalid.game_scene = load("res://scenes/characters/scar.tscn")
	expect(not invalid.play_game() and invalid.get_node("Game").get_child_count() == 0,
		"A scene without the game state/music/suspension interface is rejected before starting")
	invalid.queue_free()
	await process_frame
	if failed:
		quit(1)
		return
	var closing = load(MAIN).instantiate()
	root.add_child(closing)
	await layout()
	print("PASS: Centered 0.9x–1.1x START breathing with fixed hitbox; actual credits/back/music/mute, Play into Ker and native Quit.")
	create_timer(1.0).timeout.connect(func():
		push_error("FAIL: Native Quit did not close the game")
		quit(1))
	await click(closing.find_child("QuitButton", true, false))

func layout() -> void:
	await process_frame
	await process_frame

func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
	await layout()

func send_key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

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
