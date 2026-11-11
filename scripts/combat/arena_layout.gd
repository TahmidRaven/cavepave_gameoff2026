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
@export_range(1, 31) var friendly_columns := 4:
	set(value):
		friendly_columns = value
		emit_changed()

func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < columns and cell.y >= 0 and cell.y < rows

func initial_territory() -> Array[int]:
	var territory: Array[int] = []
	for row in range(rows):
		for column in range(columns):
			territory.append(0 if column < friendly_columns else 1)
	return territory
