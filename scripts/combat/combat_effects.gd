extends Node2D

@export var spark_scene: PackedScene
@export var explosion_scene: PackedScene
@export_range(1, 128) var max_active := 48
const ARTIST_FRAMES = preload("res://resources/cavepave/frames/combat_effects.tres")
const INK_BOUNDS = {
	&"sword": Rect2(14, 7, 61, 50), &"dagger": Rect2(37, 17, 44, 63),
	&"mantis": Rect2(24, 25, 62, 61), &"gun_poof": Rect2(22, 21, 62, 46),
	&"taze": Rect2(1, 0, 99, 100),
}

func artist(clip: StringName, at: Vector2, facing := 1, world := true, visible_size := Vector2.ZERO) -> void:
	if max_active < 1 or not ARTIST_FRAMES.has_animation(clip):
		return
	var effect := AnimatedSprite2D.new()
	effect.sprite_frames = ARTIST_FRAMES
	effect.animation = clip
	effect.position = at
	effect.flip_h = facing < 0
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effect.scale = Vector2.ONE * 1.8
	var ink: Rect2 = INK_BOUNDS[clip]
	effect.offset = Vector2(50, 50) - ink.get_center()
	if facing < 0:
		effect.offset.x = -effect.offset.x
	if visible_size != Vector2.ZERO:
		effect.scale = Vector2.ONE * minf(visible_size.x / ink.size.x, visible_size.y / ink.size.y)
	var active: Array[Node] = $World.get_children() + $Casting.get_children()
	if active.size() >= max_active:
		active[0].free()
	effect.animation_finished.connect(effect.queue_free)
	($World if world else $Casting).add_child(effect)
	effect.play(clip)

func spark(at: Vector2, tint: Color, scale_factor := 2.0, world := true) -> void:
	_spawn(spark_scene, at, tint, scale_factor, $World if world else $Casting)

func explode(at: Vector2) -> void:
	_spawn(explosion_scene, at, Color.WHITE, 1.0, $World)

func clear() -> void:
	for layer: Node2D in [$World, $Casting]:
		for effect in layer.get_children():
			effect.free()

func set_world_frozen(value: bool) -> void:
	$World.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT

func configuration_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if max_active < 1:
		errors.append("Use a positive active VFX limit.")
	for scene: PackedScene in [spark_scene, explosion_scene]:
		if scene == null or not scene.can_instantiate():
			errors.append("Assign both pixel VFX scenes.")
			continue
		var candidate := scene.instantiate()
		errors.append_array(_effect_errors(candidate))
		candidate.free()
	return errors

func _effect_errors(candidate: Node) -> PackedStringArray:
	if not candidate is AnimatedSprite2D:
		return PackedStringArray(["VFX scenes need an AnimatedSprite2D root."])
	if candidate.sprite_frames == null or not candidate.sprite_frames.has_animation(candidate.animation):
		return PackedStringArray(["VFX need SpriteFrames and a valid animation."])
	if candidate.sprite_frames.get_frame_count(candidate.animation) < 1 or candidate.sprite_frames.get_animation_loop(candidate.animation) or candidate.sprite_frames.get_animation_speed(candidate.animation) <= 0 or candidate.speed_scale <= 0:
		return PackedStringArray(["VFX need nonlooping frames with positive playback speed and speed scale."])
	return PackedStringArray()

func _spawn(scene: PackedScene, at: Vector2, tint: Color, scale_factor: float, layer: Node2D) -> void:
	if max_active < 1 or scene == null or not scene.can_instantiate():
		return
	var candidate := scene.instantiate()
	if not _effect_errors(candidate).is_empty():
		candidate.free()
		return
	var effect: AnimatedSprite2D = candidate
	var active: Array[Node] = $World.get_children() + $Casting.get_children()
	if active.size() >= max_active:
		active[0].free()
	effect.position = at
	effect.modulate = tint
	effect.scale = Vector2.ONE * scale_factor
	effect.animation_finished.connect(effect.queue_free)
	layer.add_child(effect)
	effect.play(effect.animation)
