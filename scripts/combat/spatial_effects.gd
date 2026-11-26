extends Node2D

@export var board_path: NodePath = ^"../Board"
@export var fields_path: NodePath = ^"../Fields"
@export var line_width := 4.0

@onready var _board = get_node(board_path)
@onready var _fields: CombatFields = get_node(fields_path)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(_board) or _board.layout == null:
		return
	var step: Vector2 = _board.cell_size()
	for field: Dictionary in _fields.snapshot():
		var progress := clampf(1.0 - field.remaining / field.duration, 0, 1)
		var color: Color = field.color
		if field.phase == &"impact":
			color.a = 1.0 - progress
		if field.kind == &"slash" and field.phase == &"impact":
			_draw_slash(field, step, color, progress)
		else:
			for cell: Vector2i in field.cells:
				var center: Vector2 = _board.cell_center(Vector2(cell)) - Vector2(0, step.y * 0.22)
				var radius := minf(step.x, step.y) * 0.28
				if field.kind in [&"heal", &"guard"]:
					_draw_support(center - Vector2(0, radius), radius, color, progress, field.kind)
				elif field.kind == &"trap":
					_draw_trap(center, radius, color, field.phase, progress)
				elif field.phase == &"windup":
					draw_arc(center, radius, 0, TAU, 24, Color(color, 0.35), 2.0)
					draw_arc(center, radius * (1.5 - progress * 0.5), -PI / 2, -PI / 2 + TAU * progress, 24, color, line_width)
					draw_line(center - Vector2(10, 0), center + Vector2(10, 0), color, 2)
				else:
					_draw_blast(center, radius, color, progress)

func _draw_slash(field: Dictionary, step: Vector2, color: Color, progress: float) -> void:
	var base: Vector2 = _board.cell_center(Vector2(field.origin)) - Vector2(0, step.y * 0.5)
	var reach := 1.0
	for cell: Vector2i in field.cells:
		reach = maxf(reach, absf(cell.x - field.origin.x))
	var points := PackedVector2Array()
	var inner := PackedVector2Array()
	for index in range(25):
		var angle := lerpf(-1.15, 1.15, index / 24.0) + (progress - 0.5) * 0.45
		var axis := Vector2(cos(angle) * field.facing * step.x * reach, sin(angle) * step.y * 1.35)
		points.append(base + axis)
		inner.append(base + axis * 0.76)
	draw_polyline(points, color, line_width * 2)
	draw_polyline(inner, Color(1, 1, 1, color.a * 0.85), line_width)
	var tip := points[points.size() / 2]
	draw_line(base, tip, Color(color, color.a * 0.5), line_width)

func _draw_trap(center: Vector2, radius: float, color: Color, phase: StringName, progress: float) -> void:
	if phase == &"impact":
		for index in range(6):
			var angle := index * TAU / 6
			var axis := Vector2(cos(angle), sin(angle))
			draw_line(center + axis * radius * 0.35, center + axis * radius * (1.7 + progress), color, line_width)
	else:
		var ring := PackedVector2Array()
		for index in range(7):
			var angle := index * TAU / 6
			ring.append(center + Vector2(cos(angle), sin(angle)) * radius)
		draw_polyline(ring, color, line_width if phase == &"armed" else 2.0)
		draw_arc(center, radius * 0.55, 0, TAU, 20, color, 2)
		for index in range(4):
			var axis := Vector2.from_angle(index * PI / 2 + PI / 4)
			draw_line(center + axis * radius * 0.5, center + axis * radius * 1.25, color, 3)

func _draw_blast(center: Vector2, radius: float, color: Color, progress: float) -> void:
	draw_circle(center, radius * (0.3 + progress), Color(color, color.a * 0.25))
	draw_arc(center, radius * (0.5 + progress * 1.5), 0, TAU, 24, color, line_width)
	var height := radius * 3.0 * (1 - progress * 0.5)
	var polygon := PackedVector2Array([center + Vector2(-radius * 0.45, 0),
		center + Vector2(-radius * 0.25, -height * 0.65), center + Vector2(0, -height),
		center + Vector2(radius * 0.3, -height * 0.5), center + Vector2(radius * 0.45, 0)])
	draw_colored_polygon(polygon, Color(color, color.a * 0.8))
	draw_line(center, center - Vector2(0, height), Color(1, 1, 1, color.a), line_width)

func _draw_support(center: Vector2, radius: float, color: Color, progress: float, kind: StringName) -> void:
	draw_arc(center, radius * (1 + progress), 0, TAU, 24, color, line_width)
	if kind == &"heal":
		for index in range(3):
			var point := center + Vector2((index - 1) * radius, -radius * progress * 2)
			draw_line(point - Vector2(8, 0), point + Vector2(8, 0), color, line_width)
			draw_line(point - Vector2(0, 8), point + Vector2(0, 8), color, line_width)
	else:
		var shield := PackedVector2Array([center + Vector2(-radius, -radius),
			center + Vector2(radius, -radius), center + Vector2(radius * 0.8, radius * 0.5),
			center + Vector2(0, radius), center + Vector2(-radius * 0.8, radius * 0.5),
			center + Vector2(-radius, -radius)])
		draw_polyline(shield, color, line_width)
