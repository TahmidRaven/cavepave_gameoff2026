extends Node2D

signal fired

@export var sprite_frames: SpriteFrames
@export var ground_anchor := Vector2(64.5, 94)
@export var ranged_anchor := Vector2(76.5, 94)
@export var native_facing_left := false
@export var firing_clip: StringName = &""
@export var firing_frame := -1

var _sprite: AnimatedSprite2D
var _facing_left := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = false
	_sprite.sprite_frames = sprite_frames
	_sprite.frame_changed.connect(_on_frame_changed)
	add_child(_sprite)
	play_clip(&"idle")

func play_clip(animation: StringName, speed := 1.0) -> void:
	if not sprite_frames.has_animation(animation):
		animation = &"idle"
	_sprite.speed_scale = speed
	_sprite.play(animation)
	_update_anchor()

func play_once(animation: StringName, speed := 1.0) -> void:
	play_clip(animation, speed)
	await _sprite.animation_finished

func face_left(value: bool) -> void:
	_facing_left = value
	if is_instance_valid(_sprite):
		_update_anchor()

func _on_frame_changed() -> void:
	if _sprite.animation == firing_clip and _sprite.frame == firing_frame:
		fired.emit()

func _update_anchor() -> void:
	var anchor := ranged_anchor if _sprite.animation == &"ranged" else ground_anchor
	_sprite.flip_h = _facing_left != native_facing_left
	if _sprite.flip_h:
		anchor.x = sprite_frames.get_frame_texture(_sprite.animation, 0).get_width() - anchor.x
	_sprite.position = -anchor

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.24))
	draw_circle(Vector2.ZERO, 22, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
