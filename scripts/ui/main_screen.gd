extends Node

@export var game_scene: PackedScene
@export var in_game_menu_music: AudioStream = preload("res://assets/cavepave/audio_update/music/mainmenu.ogg")

const START_BREATHE_SECONDS := 2.4

var _game: Node
var _music_muted := false
var _start_breathe_time := 0.0

@onready var _music: AudioStreamPlayer = $Music
@onready var _start_artwork: TextureRect = %PlayButton.get_node("StartArtwork")

func _ready() -> void:
	_start_artwork.resized.connect(_center_start_artwork)
	_center_start_artwork()
	get_window().theme = preload("res://assets/ui/demo_theme.tres")
	%PlayButton.pressed.connect(play_game)
	%ResumeButton.pressed.connect(resume_game)
	%CreditsButton.pressed.connect(show_credits)
	%BackButton.pressed.connect(close_credits)
	%QuitButton.pressed.connect(_quit_game)
	%MusicButton.pressed.connect(func(): set_music_muted(not _music_muted))
	%CreditsBody.meta_clicked.connect(_open_credit_link)
	%QuitButton.visible = not OS.has_feature("web")
	%CreditsPanel.hide()
	%ResumeButton.hide()
	%MenuStatus.hide()
	var track := _music.stream.duplicate() as AudioStream
	track.loop = true
	_music.stream = track
	set_music_muted(false)
	_music.play()
	%PlayButton.grab_focus()

func _center_start_artwork() -> void:
	_start_artwork.pivot_offset = _start_artwork.size * 0.5

func _process(delta: float) -> void:
	if not _start_artwork.is_visible_in_tree():
		return
	_start_breathe_time = fmod(_start_breathe_time + delta, START_BREATHE_SECONDS)
	var breathe := 1.0 - 0.1 * cos(TAU * _start_breathe_time / START_BREATHE_SECONDS)
	# Animate only the supplied lettering; the button's click target stays fixed.
	_start_artwork.scale = Vector2.ONE * breathe

func get_menu_state() -> Dictionary:
	var view: StringName = &"game"
	if $MenuUI.visible:
		view = &"credits" if %CreditsPanel.visible else &"main"
	return {"view": view, "has_game": _game != null,
		"muted": _game.get_demo_state().music.muted if _game != null else _music_muted,
		"music_playing": _music.playing}

func open_menu() -> bool:
	if _game == null or $MenuUI.visible:
		return false
	set_music_muted(_game.get_demo_state().music.muted)
	_game.set_menu_suspended(true)
	%CreditsPanel.hide()
	%MainPanel.show()
	%PlayButton.hide()
	%ResumeButton.show()
	$MenuUI.visible = true
	var track := in_game_menu_music.duplicate() as AudioStream
	track.loop = true
	_music.stream = track
	_music.play()
	%ResumeButton.grab_focus()
	return true

func resume_game() -> bool:
	if _game == null or not $MenuUI.visible or %CreditsPanel.visible:
		return false
	_music.stop()
	_game.set_menu_suspended(false)
	$MenuUI.visible = false
	get_viewport().gui_release_focus()
	return true

func show_credits() -> bool:
	if not $MenuUI.visible:
		return false
	%MainPanel.hide()
	%CreditsPanel.show()
	%CreditsScroll.scroll_vertical = 0
	%BackButton.grab_focus()
	return true

func close_credits() -> bool:
	if not $MenuUI.visible or not %CreditsPanel.visible:
		return false
	%CreditsPanel.hide()
	%MainPanel.show()
	%CreditsButton.grab_focus()
	return true

func play_game() -> bool:
	if _game != null or %CreditsPanel.visible:
		return false
	if game_scene == null or not game_scene.can_instantiate():
		%MenuStatus.text = "Assign a playable game scene."
		%MenuStatus.show()
		return false
	var candidate := game_scene.instantiate()
	if not candidate.has_method("set_music_muted") or not candidate.has_method("set_menu_suspended") or not candidate.has_method("get_demo_state"):
		candidate.free()
		%MenuStatus.text = "Game scene needs menu controls."
		%MenuStatus.show()
		return false
	_game = candidate
	set_process(false)
	_music.stop()
	$Game.add_child(_game)
	_game.set_music_muted(_music_muted)
	$MenuUI.visible = false
	get_viewport().gui_release_focus()
	return true

func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_music.volume_db = -80.0 if muted else -12.0
	%MusicButton.tooltip_text = "Music: muted  /  M" if muted else "Music: on  /  M"
	%MusicButton.modulate = Color(0.65, 0.65, 0.65) if muted else Color.WHITE
	if _game != null:
		_game.set_music_muted(muted)

func _open_credit_link(meta: Variant) -> void:
	var url := str(meta)
	if url.begins_with("https://"):
		OS.shell_open(url)

func _quit_game() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key != KEY_ESCAPE:
		return
	var handled := false
	if %CreditsPanel.visible:
		handled = close_credits()
	elif _game != null:
		handled = resume_game() if $MenuUI.visible else open_menu()
	if handled:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not $MenuUI.visible or not event is InputEventKey or not event.pressed:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if %CreditsPanel.visible and %CreditsScroll.has_focus() and key in [KEY_PAGEDOWN, KEY_PAGEUP, KEY_HOME, KEY_END]:
		var scroll: ScrollContainer = %CreditsScroll
		match key:
			KEY_PAGEDOWN:
				scroll.scroll_vertical += int(scroll.size.y)
			KEY_PAGEUP:
				scroll.scroll_vertical -= int(scroll.size.y)
			KEY_HOME:
				scroll.scroll_vertical = 0
			KEY_END:
				scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		get_viewport().set_input_as_handled()
		return
	if event.echo:
		return
	if key == KEY_M:
		set_music_muted(not _music_muted)
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
