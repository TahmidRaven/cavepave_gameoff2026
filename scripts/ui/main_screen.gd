extends Node

@export var game_scene: PackedScene

var _game: Node
var _music_muted := false

@onready var _music: AudioStreamPlayer = $Music

func _ready() -> void:
	get_window().theme = preload("res://assets/ui/demo_theme.tres")
	%PlayButton.pressed.connect(play_game)
	%CreditsButton.pressed.connect(show_credits)
	%BackButton.pressed.connect(close_credits)
	%QuitButton.pressed.connect(_quit_game)
	%MusicButton.pressed.connect(func(): set_music_muted(not _music_muted))
	%CreditsBody.meta_clicked.connect(_open_credit_link)
	%QuitButton.visible = not OS.has_feature("web")
	%CreditsPanel.hide()
	%MenuStatus.hide()
	var track := _music.stream.duplicate() as AudioStreamMP3
	track.loop = true
	_music.stream = track
	set_music_muted(false)
	_music.play()
	%PlayButton.grab_focus()

func get_menu_state() -> Dictionary:
	return {"view": &"game" if _game != null else (&"credits" if %CreditsPanel.visible else &"main"),
		"muted": _music_muted, "music_playing": _music.playing}

func show_credits() -> bool:
	if _game != null:
		return false
	%MainPanel.hide()
	%CreditsPanel.show()
	%CreditsScroll.scroll_vertical = 0
	%BackButton.grab_focus()
	return true

func close_credits() -> bool:
	if _game != null or not %CreditsPanel.visible:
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
	if not candidate.has_method("set_music_muted"):
		candidate.free()
		%MenuStatus.text = "Game scene needs music controls."
		%MenuStatus.show()
		return false
	_game = candidate
	_music.stop()
	$Game.add_child(_game)
	_game.set_music_muted(_music_muted)
	$MenuUI.visible = false
	get_viewport().gui_release_focus()
	return true

func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_music.volume_db = -80.0 if muted else -12.0
	%MusicButton.text = "Music: muted  /  M" if muted else "Music: on  /  M"

func _open_credit_link(meta: Variant) -> void:
	var url := str(meta)
	if url.begins_with("https://"):
		OS.shell_open(url)

func _quit_game() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if _game != null or not event is InputEventKey or not event.pressed:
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
	elif event.is_action_pressed(&"ui_cancel") and close_credits():
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
