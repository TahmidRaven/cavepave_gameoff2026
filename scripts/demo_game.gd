extends Node2D

@export var opening_lines: Array[DialogueLine] = []
@export var encounter_lines: Array[DialogueLine] = []
@export var victory_line: DialogueLine
@export var return_line: DialogueLine
@export var movement_bounds := Rect2(70, 635, 1140, 55)
@export var village_exit_x := 1040.0
@export var forest_exit_x := 210.0
@export var scar_interaction_radius := 150.0
@export_file("*.mp3") var title_music := "res://assets/audio/titlescreen.mp3"
@export_file("*.mp3") var field_music := "res://assets/audio/predemo.mp3"

var _mode: StringName = &"dialogue"
var _zone: StringName = &"village"
var _after_dialogue: StringName = &"exploration"
var _music_muted := false
var _music_track := ""
var _menu_suspended := false
var _resume_blocked_actions: Array[StringName] = []
var _resume_input_frame := -1

@onready var _arthur = $Exploration/Arthur
@onready var _scar = $Exploration/Scar
@onready var _dialogue = $UI/DialogueDock/DialogueBox
@onready var _battle = $UI/Battle
@onready var _prompt: Label = %InteractionPrompt
@onready var _music: AudioStreamPlayer = $Music

func _ready() -> void:
	get_window().theme = preload("res://assets/ui/demo_theme.tres")
	$Exploration/Village/Ker.face_left(true)
	_play_music(title_music)
	_dialogue.finished.connect(_on_dialogue_finished)
	_battle.return_requested.connect(_on_battle_return)
	_set_zone(&"village", $Spawns/VillageStart.position)
	_arthur.set_physics_process(false)
	_dialogue.open(opening_lines)
	_update_prompt()

func get_demo_state() -> Dictionary:
	return {"mode": _mode, "zone": _zone, "arthur_position": _arthur.position, "dialogue_active": _dialogue.is_active(), "dialogue_text": _dialogue.get_current_text(), "battle": _battle.get_state(), "menu_suspended": _menu_suspended, "music": {"track": _music_track, "playing": _music.playing, "muted": _music_muted, "paused": _music.stream_paused}}

func set_menu_suspended(value: bool) -> void:
	if value == _menu_suspended:
		return
	_menu_suspended = value
	if _mode == &"battle":
		_battle.set_paused(value)
	if not value and _mode == &"exploration":
		_resume_blocked_actions.clear()
		_resume_input_frame = Engine.get_physics_frames()
		for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"run", &"jump"]:
			# Jump uses a physics just-pressed edge, which can outlive the GUI
			# frame that activated Resume. Check its release in physics time.
			if action == &"jump" or Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
				_resume_blocked_actions.append(action)
		_arthur.set_physics_process(_resume_blocked_actions.is_empty())
	process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	_music.stream_paused = value
	$Exploration.visible = not value
	$UI.visible = not value

func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_music.volume_db = -80.0 if muted else -12.0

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
	return _dialogue.advance() if not _menu_suspended else false

func interact() -> bool:
	if _mode != &"exploration" or _menu_suspended:
		return false
	if _zone == &"village" and _arthur.position.x > village_exit_x:
		_set_zone(&"forest", $Spawns/ForestStart.position)
		return true
	if _zone == &"forest" and _arthur.position.x < forest_exit_x:
		_set_zone(&"village", $Spawns/VillageReturn.position)
		return true
	if _zone == &"forest" and _arthur.position.distance_to(_scar.position) < scar_interaction_radius:
		_open_dialogue(encounter_lines, &"battle")
		return true
	return false

func retry_battle() -> bool:
	return _battle.retry_encounter() if _mode == &"battle" and not _menu_suspended else false

func return_from_battle() -> bool:
	return _battle.request_return() if _mode == &"battle" and not _menu_suspended else false

func _open_dialogue(lines: Array[DialogueLine], next_mode: StringName) -> void:
	_mode = &"dialogue"
	_after_dialogue = next_mode
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(false)
	_dialogue.open(lines)
	_update_prompt()

func _set_zone(zone: StringName, position_in_zone: Vector2) -> void:
	_zone = zone
	$Exploration/Village.visible = zone == &"village"
	$Exploration/Forest.visible = zone == &"forest"
	_scar.visible = zone == &"forest"
	_scar.face_left(true)
	_arthur.position = position_in_zone
	_arthur.velocity = Vector2.ZERO
	_arthur.movement_bounds = movement_bounds
	_update_prompt()

func _on_dialogue_finished() -> void:
	_mode = _after_dialogue
	_play_music(field_music)
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(_mode == &"exploration")
	if _mode == &"battle":
		_battle.show()
		_battle.start_battle()
	_update_prompt()

func _on_battle_return(outcome: StringName) -> void:
	_battle.hide()
	_open_dialogue([victory_line if outcome == &"victory" else return_line], &"exploration")

func _physics_process(_delta: float) -> void:
	if not _resume_blocked_actions.is_empty():
		# Input delivered during a physics-frame signal can tag its edge for
		# the following tick. Do not unblock within that same input frame.
		if Engine.get_physics_frames() <= _resume_input_frame:
			return
		for action in _resume_blocked_actions.duplicate():
			if not Input.is_action_pressed(action) and not Input.is_action_just_pressed(action):
				_resume_blocked_actions.erase(action)
		if _resume_blocked_actions.is_empty() and _mode == &"exploration":
			_arthur.set_physics_process(true)

func _process(_delta: float) -> void:
	_update_prompt()

func _update_prompt() -> void:
	if _mode != &"exploration":
		_prompt.text = ""
	elif _zone == &"village":
		_prompt.text = "Press E to enter the forest." if _arthur.position.x > village_exit_x else ""
	else:
		if _arthur.position.distance_to(_scar.position) < scar_interaction_radius:
			_prompt.text = "Press E to talk to Scar."
		else:
			_prompt.text = "Press E to return to the village." if _arthur.position.x < forest_exit_x else ""
	_prompt.visible = not _prompt.text.is_empty()
	_prompt.position = Vector2(clampf(_arthur.position.x - _prompt.size.x * 0.5, 16.0, 1280.0 - _prompt.size.x - 16.0), _arthur.position.y - _arthur.jump_height - 132.0)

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
