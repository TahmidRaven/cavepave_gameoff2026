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
@export var friendly_color := Color("304f62")
@export var enemy_color := Color("624139")
@export var border_color := Color("b5a47c")
@export_range(0.01, 0.3) var shift_animation_seconds := 0.12

var territory: Array[int] = []
var warning_cells: Array[Vector2i] = []
var warning_progress := 0.0
var blast_cells: Array[Vector2i] = []
var _shift_row := -1
var _shift_offset := 0.0:
	set(value):
		_shift_offset = value
		queue_redraw()
var _shift_tween: Tween

func _ready() -> void:
	resized.connect(queue_redraw)

func cell_size() -> Vector2:
	return size / Vector2(layout.columns, layout.rows)

func cell_center(cell: Vector2) -> Vector2:
	return position + (cell + Vector2(0.5, 0.72)) * cell_size()

func fighter_center(cell: Vector2i) -> Vector2:
	var center := cell_center(Vector2(cell))
	if cell.y == _shift_row:
		center.x = position.x + fposmod(center.x - position.x + _shift_offset, size.x)
	return center

func animate_shift(row: int, direction: int) -> void:
	clear_shift()
	_shift_row = row
	_shift_offset = -direction * cell_size().x
	_shift_tween = create_tween()
	_shift_tween.tween_property(self, "_shift_offset", 0.0, shift_animation_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func clear_shift() -> void:
	if _shift_tween != null:
		_shift_tween.kill()
	_shift_row = -1
	_shift_offset = 0.0

func _draw() -> void:
	if layout == null:
		return
	var owners := territory if not territory.is_empty() else layout.initial_territory()
	var step := cell_size()
	for row in range(layout.rows):
		for column in range(layout.columns):
			var rect := Rect2(Vector2(column, row) * step, step).grow(-3)
			var color := friendly_color if owners[row * layout.columns + column] == 0 else enemy_color
			var tile_rect := rect
			if row == _shift_row:
				tile_rect.position.x = fposmod(tile_rect.position.x + _shift_offset, size.x)
			draw_rect(tile_rect, color)
			draw_rect(tile_rect, border_color, false, 2.0)
			if tile_rect.end.x > size.x:
				tile_rect.position.x -= size.x
				draw_rect(tile_rect, color)
				draw_rect(tile_rect, border_color, false, 2.0)
	# Telegraphs are a separate fixed layer, never part of the sliding tiles.
	for row in range(layout.rows):
		for column in range(layout.columns):
			var rect := Rect2(Vector2(column, row) * step, step).grow(-3)
			var cell := Vector2i(column, row)
			if warning_cells.has(cell):
				draw_rect(rect, Color(0.94, 0.25, 0.27, 0.22 + warning_progress * 0.35))
				draw_rect(rect.grow(-6), Color("ff8880"), false, 3.0)
				var center := rect.get_center()
				draw_line(center + Vector2(-8, 12), center + Vector2(8, 12), Color("ffb0a0"), 4.0)
			if blast_cells.has(cell):
				draw_rect(rect, Color(1, 0.6, 0.3, 0.8))
