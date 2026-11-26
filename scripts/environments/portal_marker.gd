@tool
extends Node2D

@export var caption := "Cave"
@export var tint := Color("efd38f")
@export var font: Font

func _draw() -> void:
	draw_arc(Vector2(0, -8), 24, 0, TAU, 24, Color(tint, 0.5), 2)
	draw_polyline(PackedVector2Array([Vector2(-8, -16), Vector2(0, -24), Vector2(8, -16)]), tint, 3)
	if font != null:
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(font, Vector2(-width / 2, -44), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, tint)
