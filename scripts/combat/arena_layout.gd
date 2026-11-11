@tool
class_name ArenaLayout
extends Resource

@export_range(4, 32) var columns := 8:
	set(value):
		columns = value
		emit_changed()
@export_range(2, 16) var rows := 4:
	set(value):
		rows = value
		emit_changed()
@export var cracked_cells: Array[Vector2i] = []
@export var broken_cells: Array[Vector2i] = []
@export_range(0.1, 30.0) var repair_seconds := 4.0

func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < columns and cell.y >= 0 and cell.y < rows
