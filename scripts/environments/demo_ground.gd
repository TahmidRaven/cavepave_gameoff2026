extends Node2D

@export var ground: Texture2D
@export var ground_size := Vector2(1280, 180)

func _draw() -> void:
	if ground == null:
		return
	for row in range(ceili(ground_size.y / 50.0)):
		for column in range(ceili(ground_size.x / 50.0)):
			draw_texture(ground, Vector2(column * 50, row * 50))
