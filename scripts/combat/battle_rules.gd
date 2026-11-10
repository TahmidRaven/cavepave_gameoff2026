extends RefCounted

const ARTHUR := 0
const SCAR := 1
const ARTHUR_MAX_HP := 6
const SCAR_MAX_HP := 8

var _size: Vector2i
var _state: Dictionary

func _init(board_size := Vector2i(6, 3)) -> void:
	assert(board_size.x >= 4 and board_size.x % 2 == 0 and board_size.y >= 1)
	_size = board_size
	reset()

func reset() -> void:
	var ownership: Array = []
	var tile_ids: Array = []
	for row in range(_size.y):
		var owners: Array = []
		var ids: Array = []
		for column in range(_size.x):
			owners.append(ARTHUR if column < _size.x / 2 else SCAR)
			ids.append(row * _size.x + column)
		ownership.append(owners)
		tile_ids.append(ids)
	_state = {
		"size": _size, "arthur_cell": Vector2i(1, mini(1, _size.y - 1)),
		"scar_cell": Vector2i(_size.x - 2, mini(1, _size.y - 1)),
		"ownership": ownership, "tile_ids": tile_ids, "can_move": true,
		"arthur_hp": ARTHUR_MAX_HP, "scar_hp": SCAR_MAX_HP,
		"arthur_max_hp": ARTHUR_MAX_HP, "scar_max_hp": SCAR_MAX_HP,
		"round": 1, "outcome": &"active",
	}
	_announce_warning()

func get_state() -> Dictionary:
	return _state.duplicate(true)

func preview_command(action: StringName, arguments: Dictionary = {}) -> Dictionary:
	var simulation = get_script().new(_size)
	simulation._state = get_state()
	var result: Dictionary = simulation.command(action, arguments)
	result.predicted_damage = maxi(0, int(_state.arthur_hp) - int(result.after.arthur_hp))
	return result

func command(action: StringName, arguments: Dictionary = {}) -> Dictionary:
	var before := get_state()
	if _state.outcome != &"active":
		return _rejected("The encounter is over. Retry to play again.")
	if action == &"move":
		var cell: Variant = arguments.get("cell")
		if not cell is Vector2i or not _inside(cell) or not _state.can_move:
			return _rejected("Choose one available friendly step.")
		var distance: Vector2i = cell - _state.arthur_cell
		if absi(distance.x) + absi(distance.y) != 1:
			return _rejected("Move one orthogonal cell.")
		if _state.ownership[cell.y][cell.x] != ARTHUR or cell == _state.scar_cell:
			return _rejected("That cell is not empty friendly territory.")
		_state.arthur_cell = cell
		_state.can_move = false
		return {"accepted": true, "before": before, "after": get_state(), "events": [{"kind": &"move"}]}
	if action == &"attack":
		if _state.arthur_cell.y != _state.scar_cell.y:
			return _rejected("Line up with Scar's row before firing.")
		_state.scar_hp = maxi(0, int(_state.scar_hp) - 2)
		return _complete_action(before, [{"kind": &"attack", "source": _state.arthur_cell, "target": _state.scar_cell, "damage": 2}])
	if action == &"shift":
		var row: Variant = arguments.get("row")
		var direction: Variant = arguments.get("direction")
		if not row is int or not direction is int or row < 0 or row >= _size.y or absi(direction) != 1:
			return _rejected("Select a row and shift one cell left or right.")
		var owners: Array = _state.ownership[row].duplicate()
		var ids: Array = _state.tile_ids[row].duplicate()
		for column in range(_size.x):
			var destination := posmod(column + int(direction), _size.x)
			_state.ownership[row][destination] = owners[column]
			_state.tile_ids[row][destination] = ids[column]
		for key in ["arthur_cell", "scar_cell"]:
			var cell: Vector2i = _state[key]
			if cell.y == row:
				_state[key] = Vector2i(posmod(cell.x + int(direction), _size.x), row)
		return _complete_action(before, [{"kind": &"shift", "row": row, "direction": direction}])
	if action == &"claim":
		var cell: Variant = arguments.get("cell")
		if not cell is Vector2i or not _inside(cell):
			return _rejected("Select an adjacent enemy tile.")
		var distance: Vector2i = cell - _state.arthur_cell
		if absi(distance.x) + absi(distance.y) != 1 or _state.ownership[cell.y][cell.x] != SCAR:
			return _rejected("Claim one adjacent enemy tile.")
		if cell == _state.scar_cell:
			return _rejected("An occupied tile cannot be claimed.")
		_state.ownership[cell.y][cell.x] = ARTHUR
		return _complete_action(before, [{"kind": &"claim", "cell": cell}])
	if action == &"wait":
		return _complete_action(before, [{"kind": &"wait"}])
	return _rejected("Unknown battle action.")

func _complete_action(before: Dictionary, events: Array) -> Dictionary:
	if _state.scar_hp <= 0:
		_state.outcome = &"victory"
	else:
		var damage := 2 if _state.warning_columns.has(_state.arthur_cell.x) else 0
		_state.arthur_hp = maxi(0, int(_state.arthur_hp) - damage)
		events.append({"kind": &"enemy_attack", "columns": _state.warning_columns.duplicate(), "damage": damage})
		if _state.arthur_hp <= 0:
			_state.outcome = &"defeat"
		else:
			_state.round += 1
			_state.can_move = true
			_announce_warning()
	return {"accepted": true, "before": before, "after": get_state(), "events": events}

func _announce_warning() -> void:
	var column: int = _state.arthur_cell.x
	_state.warning_pattern = &"column" if _state.round % 2 == 1 else &"barrage"
	_state.warning_columns = [column] if _state.warning_pattern == &"column" else [column, posmod(column + 1, _size.x)]

func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < _size.x and cell.y < _size.y

func _rejected(reason: String) -> Dictionary:
	return {"accepted": false, "reason": reason, "after": get_state(), "events": []}
