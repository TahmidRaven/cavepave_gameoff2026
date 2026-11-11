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

var warning_cells: Array[Vector2i] = []
var warning_progress := 0.0
var blast_cells: Array[Vector2i] = []
var cracked_cells: Array[Vector2i] = []
var broken_cells: Array[Vector2i] = []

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
			draw_rect(rect, tile_color)
			draw_rect(rect, border_color, false, 2.0)
			if broken_cells.has(cell):
				draw_rect(rect.grow(-3), Color("11191e"))
				draw_rect(rect.grow(-12), Color("596169"), false, 2.0)
			elif cracked_cells.has(cell):
				var center := rect.get_center()
				draw_polyline(PackedVector2Array([rect.position + Vector2(10, 0), center + Vector2(-8, -8), center + Vector2(8, 8), rect.end - Vector2(12, 0)]), border_color, 3.0)
				draw_line(center, Vector2(rect.end.x, rect.position.y + 8), border_color, 2.0)
			if warning_cells.has(cell):
				draw_rect(rect, Color(0.94, 0.25, 0.27, 0.22 + warning_progress * 0.35))
				draw_rect(rect.grow(-6), Color("ff8880"), false, 3.0)
			if blast_cells.has(cell):
				draw_rect(rect, Color(1, 0.6, 0.3, 0.8))
