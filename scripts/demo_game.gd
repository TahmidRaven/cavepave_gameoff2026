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
var _tutorial_seen := false

@onready var _arthur = $Exploration/Arthur
@onready var _scar = $Exploration/Scar
@onready var _dialogue = $UI/DialogueDock/DialogueBox
@onready var _battle = $UI/Battle
@onready var _title: Label = %AreaTitle
@onready var _prompt: Label = %InteractionPrompt
@onready var _music: AudioStreamPlayer = $Music
@onready var _music_button: Button = %MusicButton

func _ready() -> void:
	get_window().theme = preload("res://assets/ui/demo_theme.tres")
	$Exploration/Village/Ker.face_left(true)
	_music_button.pressed.connect(func(): set_music_muted(not _music_muted))
	_play_music(title_music)
	_dialogue.finished.connect(_on_dialogue_finished)
	_battle.return_requested.connect(_on_battle_return)
	_battle.tutorial_finished.connect(_on_tutorial_finished)
	_set_zone(&"village", $Spawns/VillageStart.position)
	_arthur.set_physics_process(false)
	_dialogue.open(opening_lines)
	_update_prompt()

func get_demo_state() -> Dictionary:
	return {"mode": _mode, "zone": _zone, "arthur_position": _arthur.position, "dialogue_active": _dialogue.is_active(), "dialogue_text": _dialogue.get_current_text(), "battle": _battle.get_state(), "tutorial": _battle.get_tutorial_state(), "music": {"track": _music_track, "playing": _music.playing, "muted": _music_muted}}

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
	return _battle.retry_encounter() if _mode == &"battle" else false

func return_from_battle() -> bool:
	return _battle.request_return() if _mode == &"battle" else false

func skip_tutorial() -> bool:
	if _mode != &"battle":
		return false
	return _battle.skip_tutorial()

func _on_tutorial_finished() -> void:
	_tutorial_seen = true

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
	_title.text = "SHIFT / VILLAGE APPROACH" if zone == &"village" else "SHIFT / FLUTTERING FOREST"
	_update_prompt()

func _on_dialogue_finished() -> void:
	_mode = _after_dialogue
	_play_music(field_music)
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(_mode == &"exploration")
	if _mode == &"battle":
		$UI/HUD.hide()
		_music_button.hide()
		_battle.show()
		if not _tutorial_seen:
			_battle.start_coached_battle()
		else:
			_battle.start_battle()
	_update_prompt()

func _on_battle_return(outcome: StringName) -> void:
	_battle.hide()
	$UI/HUD.show()
	_music_button.show()
	_open_dialogue([victory_line if outcome == &"victory" else return_line], &"exploration")

func _process(_delta: float) -> void:
	_update_prompt()

func _update_prompt() -> void:
	if _mode == &"dialogue":
		_prompt.text = "Read the conversation below."
	elif _mode != &"exploration":
		_prompt.text = ""
	elif _zone == &"village":
		_prompt.text = "Press E to enter the forest." if _arthur.position.x > village_exit_x else "Follow the path to the right."
	else:
		if _arthur.position.distance_to(_scar.position) < scar_interaction_radius:
			_prompt.text = "Press E to talk to Scar."
		else:
			_prompt.text = "Press E to return to the village." if _arthur.position.x < forest_exit_x else "Scar waits ahead."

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
