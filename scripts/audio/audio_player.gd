extends Node

@export var sound: AudioStream
@export var trigger_keys: Array[Key] = []

var _key_player: AudioStreamPlayer
var _held_keys: Array[Key] = []

func _ready() -> void:
	_key_player = AudioStreamPlayer.new()
	add_child(_key_player)

func play_temp_sound(stream: AudioStream) -> void:
	if stream == null:
		return
		
	var temp_audio := AudioStreamPlayer.new()
	add_child(temp_audio)
	temp_audio.stream = stream
	temp_audio.play()
	temp_audio.finished.connect(temp_audio.queue_free)

func _on_pressed() -> void:
	play_temp_sound(sound)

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
