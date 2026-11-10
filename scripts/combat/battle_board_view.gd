extends Control

signal cell_selected(cell: Vector2i)

const DemoTheme = preload("res://scripts/ui/demo_theme.gd")
const ArthurScene = preload("res://scenes/characters/battle_arthur.tscn")
const ScarScene = preload("res://scenes/characters/scar.tscn")
const CELL := 112.0
const SHOT := Color("f16d70")
const TILES := [preload("res://assets/tiles/village/pixil-frame-0.png"), preload("res://assets/tiles/village/pixil-frame-1.png"), preload("res://assets/tiles/village/pixil-frame-2.png")]

var _state: Dictionary = {}
var _actors: Dictionary = {}
var _shift_row := -1
var _shift_direction := 0
var _shift_progress := 0.0
var _preview_row := -1
var _preview_direction := 0
var _preview_progress := 0.0
var _preview_tween: Tween
var _preview_ghosts: Dictionary = {}
var _beam_from := Vector2.ZERO
var _beam_to := Vector2.ZERO
var _beam_alpha := 0.0
var _flash_columns: Array = []
var _flash_alpha := 0.0
var _effect_speed := 1.0
var _enemy_damage := 0
var _highlighted_cell := Vector2i(-1, -1)
var _highlighted_row := -1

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
	clear_preview()
	_shift_row = -1
	_beam_alpha = 0.0
	_flash_alpha = 0.0
	for actor in _actors.values():
		actor.modulate = Color.WHITE
		actor.play_clip(&"idle")
	queue_redraw()

func preview_shift(row: int, direction: int) -> void:
	clear_preview()
	_preview_row = row
	_preview_direction = direction
	_highlighted_row = row
	for key in _actors:
		var cell: Vector2i = _state[key]
		if cell.y != row:
			continue
		_actors[key].modulate.a = 0.85
		if cell.x + direction < 0 or cell.x + direction >= int(_state.size.x):
			var ghost = (ArthurScene if key == "arthur_cell" else ScarScene).instantiate()
			add_child(ghost)
			ghost.modulate.a = 0.85
			ghost.face_left(_state.arthur_cell.x > _state.scar_cell.x if key == "arthur_cell" else _state.scar_cell.x > _state.arthur_cell.x)
			_preview_ghosts[key] = ghost
	_set_preview_progress(0.0)
	_preview_tween = create_tween().set_loops()
	_preview_tween.tween_method(_set_preview_progress, 0.0, 1.0, 0.8)
	_preview_tween.tween_interval(1.0)
	_preview_tween.tween_callback(_set_preview_progress.bind(0.0))
	_preview_tween.tween_interval(0.3)

func clear_preview() -> void:
	if _preview_tween != null:
		_preview_tween.kill()
		_preview_tween = null
	for ghost in _preview_ghosts.values():
		ghost.queue_free()
	_preview_ghosts.clear()
	if _preview_row >= 0:
		for key in _actors:
			_actors[key].position = _foot(_state[key])
			_actors[key].modulate.a = 1.0
	_preview_row = -1
	_preview_progress = 0.0
	_highlighted_row = -1
	queue_redraw()

func highlight_row(row: int) -> void:
	_highlighted_row = row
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

func _set_preview_progress(value: float) -> void:
	_preview_progress = value
	for key in _actors:
		var cell: Vector2i = _state[key]
		if cell.y == _preview_row:
			_actors[key].position = _foot(cell) + Vector2(_preview_direction * value * CELL, 0)
			if _preview_ghosts.has(key):
				_preview_ghosts[key].position = _actors[key].position - Vector2(_preview_direction * _state.size.x * CELL, 0)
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
			elif row == _preview_row:
				x += _preview_direction * _preview_progress * CELL
			_draw_tile(Vector2(x, row * CELL), _state.tile_ids[row][column], _state.ownership[row][column])
			if x < 0:
				_draw_tile(Vector2(x + width, row * CELL), _state.tile_ids[row][column], _state.ownership[row][column])
			elif x + CELL > width:
				_draw_tile(Vector2(x - width, row * CELL), _state.tile_ids[row][column], _state.ownership[row][column])
	for column in (_state.warning_columns if _state.outcome == &"active" else []):
		var strip := Rect2(column * CELL + 3, 3, CELL - 9, size.y - 9)
		draw_rect(strip, Color(0.65, 0.08, 0.14, 0.42))
		draw_rect(strip, SHOT, false, 3)
		draw_rect(Rect2(strip.position, Vector2(strip.size.x, 30)), Color(0.3, 0.025, 0.055, 0.95))
		draw_string(font, strip.position + Vector2(20, 24), "SHOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, SHOT)
		for y in [46.0, size.y - 24.0]:
			var tip := Vector2(column * CELL + CELL / 2, y + 8)
			draw_polyline(PackedVector2Array([tip + Vector2(-10, -10), tip, tip + Vector2(10, -10)]), SHOT, 3)
	if _highlighted_cell.x >= 0:
		var target := Rect2(Vector2(_highlighted_cell) * CELL + Vector2(3, 3), Vector2(CELL - 9, CELL - 9))
		draw_rect(target, DemoTheme.GOLD, false, 4)
		draw_string(font, target.position + Vector2(20, 58), "STEP", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, DemoTheme.GOLD)
	if _highlighted_row >= 0:
		draw_rect(Rect2(1, _highlighted_row * CELL + 1, width - 7, CELL - 7), DemoTheme.GOLD, false, 3)
	if _preview_row >= 0:
		var cell: Vector2i = _state.arthur_cell
		if cell.y == _preview_row:
			var next := Vector2i(posmod(cell.x + _preview_direction, int(_state.size.x)), cell.y)
			var target := Rect2(Vector2(next) * CELL + Vector2(7, 7), Vector2(CELL - 18, CELL - 18))
			var color: Color = SHOT if _state.warning_columns.has(next.x) else DemoTheme.FRIEND
			draw_rect(target, color, false, 3)
			var from := Vector2((cell.x + 0.5) * CELL, (cell.y + 1) * CELL - 24)
			var to := Vector2((next.x + 0.5) * CELL, from.y)
			if absi(next.x - cell.x) == 1:
				draw_line(from, to, DemoTheme.GOLD, 4)
			else:
				draw_line(from, Vector2(width - 8 if _preview_direction > 0 else 8, from.y), DemoTheme.GOLD, 4)
				draw_line(Vector2(8 if _preview_direction > 0 else width - 8, from.y), to, DemoTheme.GOLD, 4)
			draw_polyline(PackedVector2Array([to + Vector2(-_preview_direction * 12, -9), to, to + Vector2(-_preview_direction * 12, 9)]), DemoTheme.GOLD, 4)
	if _beam_alpha > 0:
		draw_line(_beam_from, _beam_to, Color(1, 0.82, 0.42, _beam_alpha), 5)
	for column in _flash_columns:
		if _flash_alpha > 0:
			draw_rect(Rect2(column * CELL, 0, CELL - 5, size.y), Color(SHOT, _flash_alpha * 0.8))

func _draw_tile(position_in_grid: Vector2, tile_id: int, owner: int) -> void:
	var rect := Rect2(position_in_grid + Vector2(2, 2), Vector2(CELL - 7, CELL - 7))
	var clipped := rect.intersection(Rect2(Vector2.ZERO, size))
	if not clipped.has_area():
		return
	var texture: Texture2D = TILES[tile_id % TILES.size()]
	var source := Rect2((clipped.position - rect.position) / rect.size * texture.get_size(), clipped.size / rect.size * texture.get_size())
	draw_texture_rect_region(texture, clipped, source)
	draw_rect(clipped, Color(0.025, 0.03, 0.05, 0.3))
	var tint: Color = DemoTheme.FRIEND if owner == 0 else Color("8e8cb4")
	draw_rect(clipped, Color(tint, 0.18))
	draw_rect(clipped, Color(tint, 0.8), false, 1.5)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _state.is_empty():
		var cell := Vector2i(floori(event.position.x / CELL), floori(event.position.y / CELL))
		if cell.x >= 0 and cell.y >= 0 and cell.x < _state.size.x and cell.y < _state.size.y:
			cell_selected.emit(cell)
			accept_event()
