extends Node2D

signal battle_action_finished

const DemoTheme = preload("res://scripts/ui/demo_theme.gd")

var _mode: StringName = &"dialogue"
var _zone: StringName = &"village"
var _title: Label
var _prompt: Label
var _after_dialogue: StringName = &"exploration"
var _music: AudioStreamPlayer
var _music_button: Button
var _music_muted := false
var _music_track := ""
var _tutorial_seen := false

@onready var _arthur = $Exploration/Arthur
@onready var _scar = $Exploration/Scar
@onready var _dialogue = $UI/DialogueDock/DialogueBox
@onready var _battle = $UI/Battle

func _ready() -> void:
	get_window().theme = preload("res://assets/ui/demo_theme.tres")
	_music = AudioStreamPlayer.new()
	add_child(_music)
	var music_overlay := Control.new()
	music_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(music_overlay)
	_music_button = DemoTheme.button("Music: on  /  M")
	_music_button.position = Vector2(1000, 28)
	_music_button.custom_minimum_size.x = 232
	_music_button.pressed.connect(func(): set_music_muted(not _music_muted))
	music_overlay.add_child(_music_button)
	_play_music("res://assets/audio/titlescreen.mp3")
	var ui := $UI/HUD
	for area in [Rect2(0, 0, 1280, 152), Rect2(0, 682, 1280, 38)]:
		var shade := ColorRect.new()
		shade.position = area.position
		shade.size = area.size
		shade.color = Color(0.04, 0.035, 0.03, 0.55)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(shade)
	_title = DemoTheme.label("SHIFT / A FIELD TEST", 48, DemoTheme.PAPER)
	_title.position = Vector2(42, 28)
	ui.add_child(_title)
	var subtitle := DemoTheme.label("ARTHUR vs SCAR    /    PLAYABLE MECHANIC DEMO", 32, DemoTheme.GOLD)
	subtitle.position = Vector2(44, 72)
	ui.add_child(subtitle)
	_prompt = DemoTheme.label("", 32)
	_prompt.position = Vector2(44, 112)
	ui.add_child(_prompt)
	var controls := DemoTheme.label("WASD / arrows  move     Shift  run     Space  hop     E  interact", 32, DemoTheme.PAPER)
	controls.position = Vector2(42, 692)
	ui.add_child(controls)
	_dialogue.finished.connect(_on_dialogue_finished)
	_battle.return_requested.connect(_on_battle_return)
	_battle.tutorial_finished.connect(_on_tutorial_finished)
	_battle.action_finished.connect(battle_action_finished.emit)
	_set_zone(&"village", Vector2(160, 660))
	_arthur.set_physics_process(false)
	_dialogue.open([
		{"speaker": "Arthur", "text": "A quiet village. A restless forest. Something is guarding the path ahead."},
		{"speaker": "Field notes", "text": "Walk to the right-hand trail and press E. This short demonstration ends with Arthur facing Scar on a shifting battlefield."},
	])

func get_demo_state() -> Dictionary:
	return {"mode": _mode, "zone": _zone, "arthur_position": _arthur.position, "dialogue_active": _dialogue.is_active(), "dialogue_text": _dialogue.get_current_text(), "battle": _battle.get_state(), "tutorial": _battle.get_tutorial_state(), "available_actions": _battle.get_available_actions(), "action_preview": _battle.get_action_preview(), "music": {"track": _music_track, "playing": _music.playing, "muted": _music_muted}}

func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_music.volume_db = -80.0 if muted else -12.0
	_music_button.text = "Music: muted  /  M" if muted else "Music: on  /  M"

func _play_music(path: String) -> void:
	if _music_track == path:
		return
	_music_track = path
	var stream := load(path).duplicate() as AudioStreamMP3
	stream.loop = true
	_music.stream = stream
	set_music_muted(_music_muted)
	_music.play()

func _exit_tree() -> void:
	_music.stop()
	_music.stream = null

func advance_dialogue() -> bool:
	return _dialogue.advance()

func interact() -> bool:
	if _mode != &"exploration":
		return false
	if _zone == &"village" and _arthur.position.x > 1040:
		_set_zone(&"forest", Vector2(170, 660))
		return true
	if _zone == &"forest" and _arthur.position.x < 210:
		_set_zone(&"village", Vector2(1080, 660))
		return true
	if _zone == &"forest" and _arthur.position.distance_to(_scar.position) < 150:
		_open_dialogue([
			{"speaker": "Arthur", "text": "Scar's cannon is waking up. The marked columns show where the next shot will land."},
			{"speaker": "Field notes", "text": "Take one step, then Attack, Shift, or Wait. Shift carries tiles and actors, but never moves the attack warning."},
		], &"battle")
		return true
	return false

func battle_command(action: StringName, arguments: Dictionary = {}) -> Dictionary:
	if _mode != &"battle":
		return {"accepted": false, "reason": "No battle is active."}
	return await _battle.perform(action, arguments)

func retry_battle() -> bool:
	return _battle.retry_encounter() if _mode == &"battle" else false

func return_from_battle() -> bool:
	return _battle.request_return() if _mode == &"battle" else false

func skip_tutorial() -> bool:
	if _mode != &"battle":
		return false
	return await _battle.skip_tutorial()

func _on_tutorial_finished() -> void:
	_tutorial_seen = true

func _open_dialogue(lines: Array, next_mode: StringName) -> void:
	_mode = &"dialogue"
	_after_dialogue = next_mode
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(false)
	_dialogue.open(lines)

func _set_zone(zone: StringName, position_in_zone: Vector2) -> void:
	_zone = zone
	$Exploration/Village.visible = zone == &"village"
	$Exploration/Forest.visible = zone == &"forest"
	_scar.visible = zone == &"forest"
	_scar.face_left(true)
	_arthur.position = position_in_zone
	_arthur.velocity = Vector2.ZERO
	_arthur.movement_bounds = Rect2(70, 635, 1140, 55)
	_title.text = "SHIFT / VILLAGE APPROACH" if zone == &"village" else "SHIFT / FLUTTERING FOREST"

func _on_dialogue_finished() -> void:
	_mode = _after_dialogue
	_play_music("res://assets/audio/predemo.mp3")
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(_mode == &"exploration")
	if _mode == &"battle":
		$UI/HUD.hide()
		_battle.show()
		if not _tutorial_seen:
			_battle.start_coached_battle()
		else:
			_battle.start_battle()

func _on_battle_return(outcome: StringName) -> void:
	_battle.hide()
	$UI/HUD.show()
	var line := "Scar is disabled. Changing the battlefield changed the outcome." if outcome == &"victory" else "Back in the forest. Scar is ready for another test when I am."
	_open_dialogue([{"speaker": "Arthur", "text": line}], &"exploration")

func _process(_delta: float) -> void:
	if _mode == &"dialogue":
		_prompt.text = "Read the field notes below."
	elif _zone == &"village":
		_prompt.text = "E  /  Take the forest trail" if _arthur.position.x > 1040 else "Follow the path to the right."
	else:
		if _arthur.position.distance_to(_scar.position) < 150:
			_prompt.text = "E  /  Talk to Scar and start the field test"
		else:
			_prompt.text = "E  /  Return to the village" if _arthur.position.x < 210 else "Scar waits ahead."

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_M:
		set_music_muted(not _music_muted)
		get_viewport().set_input_as_handled()
	elif _mode == &"dialogue" and key == KEY_E:
		advance_dialogue()
		get_viewport().set_input_as_handled()
	elif _mode == &"exploration" and key == KEY_E:
		interact()
		get_viewport().set_input_as_handled()
