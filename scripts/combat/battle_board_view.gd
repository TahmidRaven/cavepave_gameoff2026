extends Control

signal cell_selected(cell: Vector2i)

const DemoTheme = preload("res://scripts/ui/demo_theme.gd")
const ArthurScene = preload("res://scenes/characters/battle_arthur.tscn")
const ScarScene = preload("res://scenes/characters/scar.tscn")
const CELL := 112.0
const TILES := [preload("res://assets/tiles/village/pixil-frame-0.png"), preload("res://assets/tiles/village/pixil-frame-1.png"), preload("res://assets/tiles/village/pixil-frame-2.png")]

var _state: Dictionary = {}
var _actors: Dictionary = {}
var _shift_row := -1
var _shift_direction := 0
var _shift_progress := 0.0
var _preview_row := -1
var _preview_direction := 0
var _beam_from := Vector2.ZERO
var _beam_to := Vector2.ZERO
var _beam_alpha := 0.0
var _flash_columns: Array = []
var _flash_alpha := 0.0
var _effect_speed := 1.0
var _enemy_damage := 0
var _highlighted_cell := Vector2i(-1, -1)

func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for entry in [["arthur_cell", ArthurScene], ["scar_cell", ScarScene]]:
		var actor = entry[1].instantiate()
		add_child(actor)
		_actors[entry[0]] = actor
	_actors.arthur_cell.fired.connect(_on_arthur_fired)
	_actors.scar_cell.fired.connect(_on_scar_fired)

func show_state(state: Dictionary) -> void:
	_state = state.duplicate(true)
	custom_minimum_size = Vector2(state.size) * CELL
	size = custom_minimum_size
	for key in _actors:
		_actors[key].position = _foot(state[key])
	_actors.arthur_cell.face_left(state.arthur_cell.x > state.scar_cell.x)
	_actors.scar_cell.face_left(state.scar_cell.x > state.arthur_cell.x)
	queue_redraw()

func reset_presentation() -> void:
	_preview_row = -1
	_shift_row = -1
	_beam_alpha = 0.0
	_flash_alpha = 0.0
	for actor in _actors.values():
		actor.modulate = Color.WHITE
		actor.play_clip(&"idle")
	queue_redraw()

func preview_shift(row: int, direction: int) -> void:
	_preview_row = row
	_preview_direction = direction
	queue_redraw()

func clear_preview() -> void:
	_preview_row = -1
	queue_redraw()

func highlight_cell(cell: Vector2i) -> void:
	_highlighted_cell = cell
	queue_redraw()

func prepare_scar() -> void:
	_actors.scar_cell.play_clip(&"prep")

func animate_move(before: Dictionary, after: Dictionary, speed: float) -> void:
	show_state(before)
	_actors.arthur_cell.play_clip(&"walk", speed)
	var tween := create_tween()
	tween.tween_property(_actors.arthur_cell, "position", _foot(after.arthur_cell), 0.18 / speed)
	await tween.finished
	_actors.arthur_cell.play_clip(&"idle")
	show_state(after)

func animate_shift(before: Dictionary, after: Dictionary, row: int, direction: int, speed: float) -> void:
	show_state(before)
	clear_preview()
	_shift_row = row
	_shift_direction = direction
	_shift_progress = 0.0
	var ghosts: Array[Node] = []
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_set_shift_progress, 0.0, 1.0, 0.46 / speed)
	for key in _actors:
		var cell: Vector2i = before[key]
		if cell.y != row:
			continue
		var actor = _actors[key]
		actor.play_clip(&"walk", speed)
		tween.tween_property(actor, "position", _foot(cell) + Vector2(direction * CELL, 0), 0.46 / speed)
		if cell.x + direction < 0 or cell.x + direction >= int(before.size.x):
			var ghost = (ArthurScene if key == "arthur_cell" else ScarScene).instantiate()
			add_child(ghost)
			ghost.position = _foot(cell) - Vector2(direction * before.size.x * CELL, 0)
			ghost.face_left(before.arthur_cell.x > before.scar_cell.x if key == "arthur_cell" else before.scar_cell.x > before.arthur_cell.x)
			ghost.play_clip(&"walk", speed)
			tween.tween_property(ghost, "position", ghost.position + Vector2(direction * CELL, 0), 0.46 / speed)
			ghosts.append(ghost)
	await tween.finished
	for ghost in ghosts:
		ghost.queue_free()
	_shift_row = -1
	for actor in _actors.values():
		actor.play_clip(&"idle")
	show_state(after)

func animate_attack(source: Vector2i, target: Vector2i, speed: float) -> void:
	_beam_from = _foot(source) - Vector2(0, 48)
	_beam_to = _foot(target) - Vector2(0, 48)
	_effect_speed = speed
	await _actors.arthur_cell.play_once(&"ranged", speed)
	_actors.arthur_cell.play_clip(&"idle")

func _on_arthur_fired() -> void:
	_beam_alpha = 1.0
	var tween := create_tween()
	tween.tween_method(_set_beam_alpha, 1.0, 0.0, 0.18 / _effect_speed)
	tween.parallel().tween_property(_actors.scar_cell, "modulate", Color.WHITE, 0.18 / _effect_speed).from(Color(2.0, 1.25, 0.8))

func animate_enemy_attack(columns: Array, damage: int, speed: float) -> void:
	_flash_columns = columns
	_enemy_damage = damage
	_effect_speed = speed
	await _actors.scar_cell.play_once(&"shoot", speed)

func _on_scar_fired() -> void:
	_flash_alpha = 1.0
	var tween := create_tween()
	tween.tween_method(_set_flash_alpha, 1.0, 0.0, 0.24 / _effect_speed)
	if _enemy_damage > 0:
		tween.parallel().tween_property(_actors.arthur_cell, "modulate", Color.WHITE, 0.24 / _effect_speed).from(Color(2.0, 0.8, 0.65))

func show_outcome(outcome: StringName) -> void:
	if outcome == &"victory":
		_actors.scar_cell.play_clip(&"idle")
		_actors.scar_cell.modulate = Color(0.55, 0.55, 0.55, 0.45)
	elif outcome == &"defeat":
		_actors.arthur_cell.modulate = Color(0.65, 0.6, 0.55, 0.45)

func _foot(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * CELL, (cell.y + 1) * CELL - 4)

func _set_shift_progress(value: float) -> void:
	_shift_progress = value
	queue_redraw()

func _set_beam_alpha(value: float) -> void:
	_beam_alpha = value
	queue_redraw()

func _set_flash_alpha(value: float) -> void:
	_flash_alpha = value
	queue_redraw()

func _draw() -> void:
	if _state.is_empty():
		return
	var font: Font = DemoTheme.FONT
	var width: float = _state.size.x * CELL
	for row in range(_state.size.y):
		for column in range(_state.size.x):
			var x := column * CELL
			if row == _shift_row:
				x += _shift_direction * _shift_progress * CELL
			_draw_tile(Vector2(x, row * CELL), _state.tile_ids[row][column], _state.ownership[row][column])
			if x < 0:
				_draw_tile(Vector2(x + width, row * CELL), _state.tile_ids[row][column], _state.ownership[row][column])
			elif x + CELL > width:
				_draw_tile(Vector2(x - width, row * CELL), _state.tile_ids[row][column], _state.ownership[row][column])
	for column in _state.warning_columns:
		for row in range(_state.size.y):
			var rect := Rect2(Vector2(column * CELL + 3, row * CELL + 3), Vector2(CELL - 9, CELL - 9))
			draw_rect(rect, Color(1, 0.94, 0.75, 0.2))
			draw_rect(rect, Color(1, 0.95, 0.77, 0.9), false, 2)
			draw_string(font, rect.position + Vector2(CELL - 28, 23), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, DemoTheme.PAPER)
	if _highlighted_cell.x >= 0:
		var target := Rect2(Vector2(_highlighted_cell) * CELL + Vector2(3, 3), Vector2(CELL - 9, CELL - 9))
		draw_rect(target, DemoTheme.GOLD, false, 4)
		draw_string(font, target.position + Vector2(20, 58), "STEP", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, DemoTheme.GOLD)
	if _preview_row >= 0:
		draw_rect(Rect2(1, _preview_row * CELL + 1, width - 7, CELL - 7), DemoTheme.GOLD, false, 3)
		for key in ["arthur_cell", "scar_cell"]:
			var cell: Vector2i = _state[key]
			if cell.y == _preview_row:
				var next := Vector2i(posmod(cell.x + _preview_direction, int(_state.size.x)), cell.y)
				var center := _foot(next) - Vector2(0, 48)
				draw_circle(center, 27, Color(0.95, 0.7, 0.37, 0.3))
				draw_arc(center, 27, 0, TAU, 24, DemoTheme.GOLD, 2)
				draw_string(font, center + Vector2(-5, 6), "A" if key == "arthur_cell" else "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, DemoTheme.PAPER)
	if _beam_alpha > 0:
		draw_line(_beam_from, _beam_to, Color(1, 0.82, 0.42, _beam_alpha), 5)
	for column in _flash_columns:
		if _flash_alpha > 0:
			draw_rect(Rect2(column * CELL, 0, CELL - 5, size.y), Color(1, 0.74, 0.35, _flash_alpha * 0.6))

func _draw_tile(position_in_grid: Vector2, tile_id: int, owner: int) -> void:
	var rect := Rect2(position_in_grid + Vector2(2, 2), Vector2(CELL - 7, CELL - 7))
	var clipped := rect.intersection(Rect2(Vector2.ZERO, size))
	if not clipped.has_area():
		return
	var texture: Texture2D = TILES[tile_id % TILES.size()]
	var source := Rect2((clipped.position - rect.position) / rect.size * texture.get_size(), clipped.size / rect.size * texture.get_size())
	draw_texture_rect_region(texture, clipped, source)
	var tint: Color = DemoTheme.FRIEND if owner == 0 else DemoTheme.DANGER
	draw_rect(clipped, Color(tint, 0.18))
	draw_rect(clipped, Color(tint, 0.8), false, 1.5)
	if rect.position.x >= 0 and rect.end.x <= size.x:
		draw_string(DemoTheme.FONT, rect.position + Vector2(8, 19), "A" if owner == 0 else "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, tint)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _state.is_empty():
		var cell := Vector2i(floori(event.position.x / CELL), floori(event.position.y / CELL))
		if cell.x >= 0 and cell.y >= 0 and cell.x < _state.size.x and cell.y < _state.size.y:
			cell_selected.emit(cell)
			accept_event()
