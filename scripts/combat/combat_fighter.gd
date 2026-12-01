class_name CombatFighter
extends Node2D

@export var stats: FighterStats
@export_enum("Arthur", "Enemy") var team := 0
@export var spawn_cell := Vector2i(1, 2)

var cell := Vector2i.ZERO
var hp := 0
var facing := 1
var _cast_pose_remaining := 0.0
var shielded := false:
	set(value):
		shielded = value
		queue_redraw()
var rooted := false:
	set(value):
		rooted = value
		queue_redraw()

@onready var _view = $View

func reset() -> void:
	cell = spawn_cell
	hp = stats.max_hp
	modulate = Color.WHITE
	facing = 1 if team == 0 else -1
	_cast_pose_remaining = 0.0
	shielded = false
	rooted = false
	_view.play_clip(&"idle")
	_view.face_left(facing < 0)

func face(direction: int) -> void:
	facing = direction
	_view.face_left(facing < 0)

func shoot(interval: float) -> void:
	if _cast_pose_remaining <= 0:
		_play_timed(_view.firing_clip, interval)

func cast_spell(effect: SpellCard.Effect) -> void:
	if effect in [SpellCard.Effect.BOLT, SpellCard.Effect.BURST]:
		# Spell projectiles retain the gun pose; basic fire uses the taser pose.
		if _cast_pose_remaining <= 0:
			_play_timed(&"ranged" if team == 0 else _view.firing_clip, stats.fire_interval)
	elif effect == SpellCard.Effect.SLASH:
		_cast_pose_remaining = 0.32
		_play_timed(&"attack", 0.32)
	else:
		_cast_pose_remaining = 0.45
		_play_timed(&"attack", 0.45)

func _physics_process(delta: float) -> void:
	_cast_pose_remaining = maxf(0.0, _cast_pose_remaining - delta)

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

func _draw() -> void:
	if shielded:
		draw_arc(Vector2(0, -40), 46, -PI * 0.65, PI * 0.65, 24, Color("80ddff"), 4)
		draw_arc(Vector2(0, -40), 52, -PI * 0.45, PI * 0.45, 20, Color(0.5, 0.85, 1, 0.35), 2)
	if rooted:
		draw_arc(Vector2(0, -10), 28, 0, TAU, 20, Color("a3ef83"), 3)
		for x in [-20, 0, 20]:
			draw_polyline(PackedVector2Array([Vector2(x - 6, 2), Vector2(x + 5, -15),
				Vector2(x - 3, -30)]), Color("a3ef83"), 4)
