extends Node2D

@export var ground: Texture2D
@export var ground_size := Vector2(1280, 180)

func _draw() -> void:
	if ground == null:
		return
	for row in range(ceili(ground_size.y / 50.0)):
		for column in range(ceili(ground_size.x / 50.0)):
			var at := Vector2(column * 50, row * 50)
			var visible_size := (ground_size - at).min(Vector2(50, 50))
			draw_texture_rect_region(ground, Rect2(at, visible_size), Rect2(Vector2.ZERO, visible_size))
