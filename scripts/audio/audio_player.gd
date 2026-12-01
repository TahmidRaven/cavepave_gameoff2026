extends Node

@export var sound: AudioStream
@export var trigger_keys: Array[Key] = []
@export var volume_db := -3.0
@export var focus_sound: AudioStream = preload("res://assets/cavepave/audio_update/ui/ui_button2.wav")

var _key_player: AudioStreamPlayer
var _focus_player: AudioStreamPlayer
var _held_keys: Array[Key] = []

func _ready() -> void:
	_key_player = AudioStreamPlayer.new()
	_key_player.volume_db = volume_db
	add_child(_key_player)
	_focus_player = AudioStreamPlayer.new()
	_focus_player.stream = focus_sound
	_focus_player.volume_db = volume_db
	add_child(_focus_player)
	if has_signal("mouse_entered"):
		connect("mouse_entered", _on_focus_sound)
	if has_signal("focus_entered"):
		connect("focus_entered", _on_focus_sound)

func _on_focus_sound() -> void:
	if focus_sound != null:
		_focus_player.play()

func play_temp_sound(stream: AudioStream) -> void:
	if stream == null:
		return
		
	var temp_audio := AudioStreamPlayer.new()
	add_child(temp_audio)
	temp_audio.stream = stream
	temp_audio.volume_db = volume_db
	temp_audio.finished.connect(temp_audio.queue_free)
	temp_audio.play()

func _on_pressed() -> void:
	play_temp_sound(sound)

func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode in trigger_keys:
		if event.echo or sound == null:
			return
			
		if event.pressed:
			if event.keycode not in _held_keys:
				_held_keys.append(event.keycode)
			_key_player.stream = sound
			_key_player.play()
		else:
			_held_keys.erase(event.keycode)
			if _held_keys.is_empty():
				_key_player.stop()
