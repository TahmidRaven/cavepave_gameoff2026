class_name CombatFighter
extends Node2D

@export var stats: FighterStats
@export_enum("Arthur territory", "Enemy territory") var team := 0
@export var spawn_cell := Vector2i(1, 2)

var cell := Vector2i.ZERO
var hp := 0
var facing := 1

@onready var _view = $View

func reset() -> void:
	cell = spawn_cell
	hp = stats.max_hp
	modulate = Color.WHITE
	facing = 1 if team == 0 else -1
	_view.play_clip(&"idle")
	_view.face_left(facing < 0)

func face(direction: int) -> void:
	facing = direction
	_view.face_left(facing < 0)

func shoot(interval: float) -> void:
	_play_timed(_view.firing_clip, interval)

func prepare(seconds: float) -> void:
	_play_timed(&"prep", seconds)

func _play_timed(clip: StringName, seconds: float) -> void:
	if not _view.sprite_frames.has_animation(clip):
		return
	var duration: float = _view.sprite_frames.get_frame_count(clip) / _view.sprite_frames.get_animation_speed(clip)
	_view.play_clip(clip, duration / seconds)

func take_hit(damage: int) -> void:
	hp = maxi(0, hp - damage)
	modulate = Color("ff8880")
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
