@tool
extends Control

@export var layout: ArenaLayout:
	set(value):
		if layout != null and layout.changed.is_connected(queue_redraw):
			layout.changed.disconnect(queue_redraw)
		layout = value
		if layout != null:
			layout.changed.connect(queue_redraw)
		queue_redraw()
@export var tile_color := Color("384149")
@export var border_color := Color("8f969b")
@export var intact_texture: Texture2D
@export var cracked_texture: Texture2D
@export var broken_texture: Texture2D
@export var texture_tint := Color(0.66, 0.68, 0.66)

var warning_cells: Array[Vector2i] = []
var warning_progress := 0.0
var blast_cells: Array[Vector2i] = []
var cracked_cells: Array[Vector2i] = []
var broken_cells: Array[Vector2i] = []
var player_cell := Vector2i(-1, -1)
var aim_cells: Array[Vector2i] = []
var spatial_previews: Array[Dictionary] = []

func _ready() -> void:
	resized.connect(queue_redraw)

func cell_size() -> Vector2:
	return size / Vector2(layout.columns, layout.rows)

func cell_center(cell: Vector2) -> Vector2:
	return position + (cell + Vector2(0.5, 0.72)) * cell_size()

func fighter_center(cell: Vector2i) -> Vector2:
	return cell_center(Vector2(cell))

func _draw() -> void:
	if layout == null:
		return
	var step := cell_size()
	for row in range(layout.rows):
		for column in range(layout.columns):
			var rect := Rect2(Vector2(column, row) * step, step).grow(-3)
			var cell := Vector2i(column, row)
			var texture := intact_texture
			if broken_cells.has(cell):
				texture = broken_texture
			elif cracked_cells.has(cell):
				texture = cracked_texture
			if texture != null:
				draw_texture_rect(texture, rect, false, texture_tint)
			else:
				draw_rect(rect, tile_color)
			var territory_color := border_color
			if layout.split_territories:
				territory_color = Color("69bde5") if column < layout.columns / 2 else Color("e78682")
				draw_rect(rect, Color(territory_color, 0.12))
			draw_rect(rect, territory_color, false, 2.0)
			if cell == player_cell:
				draw_rect(rect.grow(-4), Color("b7ecff"), false, 2.0)
			for preview in spatial_previews:
				if preview.cells.has(cell):
					draw_rect(rect.grow(-10), Color(preview.color, 0.6), false, 1.5)
			if aim_cells.has(cell):
				var center := rect.get_center()
				draw_arc(center, minf(step.x, step.y) * 0.18, 0, TAU, 24, Color("ffe498"), 2.0)
				draw_line(center - Vector2(12, 0), center + Vector2(12, 0), Color("ffe498"), 2.0)
				draw_line(center - Vector2(0, 12), center + Vector2(0, 12), Color("ffe498"), 2.0)
			if warning_cells.has(cell):
				draw_rect(rect, Color(0.94, 0.25, 0.27, 0.22 + warning_progress * 0.35))
				draw_rect(rect.grow(-6), Color("ff8880"), false, 3.0)
				draw_rect(Rect2(rect.position + Vector2(6, rect.size.y - 10), Vector2((rect.size.x - 12) * clampf(warning_progress, 0, 1), 4)), Color("ffb68b"))
			if blast_cells.has(cell):
				draw_rect(rect, Color(1, 0.6, 0.3, 0.22))
	if layout.split_territories:
		var boundary := step.x * (layout.columns / 2)
		draw_line(Vector2(boundary, 0), Vector2(boundary, size.y), Color("e9d9b0"), 3.0)
