extends Control

signal return_requested(outcome: StringName)
signal tutorial_finished
signal action_finished

const Rules = preload("res://scripts/combat/battle_rules.gd")
const BoardView = preload("res://scripts/combat/battle_board_view.gd")
const DemoTheme = preload("res://scripts/ui/demo_theme.gd")
const Tutorial = preload("res://scripts/combat/battle_tutorial.gd")

@export_range(0.25, 30.0) var presentation_speed := 1.0

var _rules = Rules.new()
var _board: Control
var _busy := false
var _selection: StringName = &"normal"
var _selected_row := -1
var _selected_direction := 0
var _round_label: Label
var _arthur_label: Label
var _scar_label: Label
var _arthur_bar: ProgressBar
var _scar_bar: ProgressBar
var _description: Label
var _action_grid: GridContainer
var _row_controls: VBoxContainer
var _confirm: Button
var _cancel: Button
var _buttons: Array[Button] = []
var _tutorial: RefCounted
var _tutorial_panel: PanelContainer
var _tutorial_text: Label
var _tutorial_button: Button
var _title_label: Label
var _action_buttons: Dictionary = {}
var _shift_buttons: Array[Dictionary] = []
var _tutorial_skip_requested := false

func _ready() -> void:
	_build_ui()
	_board.cell_selected.connect(_on_cell_selected)
	start_battle()

func start_battle() -> bool:
	if _busy:
		return false
	_tutorial = null
	_tutorial_skip_requested = false
	_tutorial_button.disabled = false
	_tutorial_panel.hide()
	_title_label.text = "SHIFT / ARTHUR vs SCAR"
	_rules.reset()
	_set_buttons_disabled(false)
	_reset_selection()
	_board.reset_presentation()
	_board.highlight_cell(Vector2i(-1, -1))
	_board.show_state(_rules.get_state())
	_board.prepare_scar()
	_update_ui(_rules.get_state())
	return true

func start_tutorial() -> bool:
	if not start_battle():
		return false
	_tutorial = Tutorial.new()
	_title_label.text = "SHIFT / PRACTICE"
	_tutorial_button.text = "Skip tutorial"
	_tutorial_panel.show()
	_update_tutorial()
	return true

func get_tutorial_state() -> Dictionary:
	return _tutorial.get_state() if _tutorial != null else {"active": false}

func retry_encounter() -> bool:
	return start_tutorial() if _tutorial != null else start_battle()

func skip_tutorial() -> bool:
	if _tutorial == null or _tutorial_skip_requested:
		return false
	if _busy:
		_tutorial_skip_requested = true
		_tutorial_button.disabled = true
		_tutorial_button.text = "Starting fight..."
		await action_finished
	_tutorial = null
	_tutorial_panel.hide()
	tutorial_finished.emit()
	return true

func get_state() -> Dictionary:
	return _rules.get_state()

func request_return() -> bool:
	if _busy:
		return false
	_tutorial = null
	_tutorial_panel.hide()
	return_requested.emit(_rules.get_state().outcome)
	return true

func perform(action: StringName, arguments: Dictionary = {}) -> Dictionary:
	if _busy:
		return {"accepted": false, "reason": "Wait for the current action to finish."}
	if _tutorial != null:
		var reason: String = _tutorial.rejection_reason(action, arguments)
		if not reason.is_empty():
			_description.text = reason
			return {"accepted": false, "reason": reason, "after": _rules.get_state()}
	var result: Dictionary = _rules.command(action, arguments)
	if not result.accepted:
		_description.text = result.reason
		return result
	_busy = true
	_set_buttons_disabled(true)
	_reset_selection()
	var display: Dictionary = result.before.duplicate(true)
	for event in result.events:
		match event.kind:
			&"move":
				await _board.animate_move(result.before, result.after, presentation_speed)
			&"attack":
				_description.text = "Arthur fires. One attack, two damage."
				await _board.animate_attack(event.source, event.target, presentation_speed)
				display.scar_hp = result.after.scar_hp
			&"shift":
				_description.text = "Tiles and actors move. The warning stays where it was."
				display.arthur_cell = result.after.arthur_cell
				display.scar_cell = result.after.scar_cell
				display.ownership = result.after.ownership.duplicate(true)
				display.tile_ids = result.after.tile_ids.duplicate(true)
				await _board.animate_shift(result.before, display, event.row, event.direction, presentation_speed)
			&"claim":
				display.ownership = result.after.ownership.duplicate(true)
				_board.show_state(display)
			&"enemy_attack":
				_description.text = "Scar fires at the announced cells."
				await _board.animate_enemy_attack(event.columns, event.damage, presentation_speed)
				display.arthur_hp = result.after.arthur_hp
		_update_stats(display)
	_board.show_state(result.after)
	_board.show_outcome(result.after.outcome)
	if result.after.outcome == &"active":
		_board.prepare_scar()
	_busy = false
	_set_buttons_disabled(false)
	if _tutorial != null:
		_tutorial.advance()
	_update_ui(result.after)
	_update_tutorial()
	action_finished.emit()
	return result

func _update_tutorial() -> void:
	if _tutorial == null:
		return
	var lesson: Dictionary = _tutorial.get_state()
	_tutorial_text.text = lesson.title + "\n" + lesson.instruction
	_description.text = lesson.instruction
	_board.highlight_cell(lesson.target)
	_tutorial_button.text = "Start fight" if lesson.step == &"complete" else "Skip tutorial"
	for action in _action_buttons:
		_action_buttons[action].disabled = action != lesson.action
	for entry in _shift_buttons:
		var reason: String = _tutorial.rejection_reason(&"shift", {"row": entry.row, "direction": entry.direction})
		entry.button.disabled = not reason.is_empty()
	if lesson.step == &"complete":
		_action_grid.hide()

func _build_ui() -> void:
	_title_label = DemoTheme.label("SHIFT / ARTHUR vs SCAR", 48)
	_title_label.position = Vector2(44, 32)
	add_child(_title_label)
	var subtitle := DemoTheme.label("MOVE THE FIELD. NOT THE WARNING.", 32, DemoTheme.GOLD)
	subtitle.position = Vector2(46, 78)
	add_child(subtitle)
	_round_label = DemoTheme.label("", 32, DemoTheme.MUTED)
	_round_label.position = Vector2(46, 118)
	add_child(_round_label)
	_arthur_label = DemoTheme.label("", 32, DemoTheme.FRIEND)
	_arthur_label.position = Vector2(46, 160)
	add_child(_arthur_label)
	_scar_label = DemoTheme.label("", 32, DemoTheme.DANGER)
	_scar_label.position = Vector2(450, 160)
	add_child(_scar_label)
	var initial: Dictionary = _rules.get_state()
	_arthur_bar = _health_bar(Vector2(46, 190), initial.arthur_max_hp, DemoTheme.FRIEND)
	_scar_bar = _health_bar(Vector2(450, 190), initial.scar_max_hp, DemoTheme.DANGER)
	_board = BoardView.new()
	_board.position = Vector2(46, 232)
	add_child(_board)
	var legend := DemoTheme.label("A: Arthur tiles   S: Scar tiles   !: locked warning", 32, DemoTheme.MUTED)
	legend.position = Vector2(46, 586)
	add_child(legend)
	var help := DemoTheme.label("WASD/arrows: step | 1 Attack  2 Claim  3 Shift  4 Wait", 32)
	help.position = Vector2(46, 622)
	add_child(help)
	var note := DemoTheme.label("Move + Shift to escape barrage. Shift uses your action.", 32, DemoTheme.GOLD)
	note.position = Vector2(46, 652)
	add_child(note)
	var panel := PanelContainer.new()
	panel.position = Vector2(762, 126)
	panel.size = Vector2(470, 548)
	panel.add_theme_stylebox_override("panel", DemoTheme.panel(Color(0.08, 0.065, 0.05, 0.94)))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(DemoTheme.label("TACTICAL ORDERS", 32, DemoTheme.GOLD))
	_description = DemoTheme.label("", 32)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(420, 112)
	column.add_child(_description)
	_action_grid = GridContainer.new()
	_action_grid.columns = 2
	_action_grid.add_theme_constant_override("h_separation", 10)
	_action_grid.add_theme_constant_override("v_separation", 10)
	column.add_child(_action_grid)
	for entry in [["1  Attack", &"attack"], ["2  Claim", &"claim"], ["3  Shift", &"shift"], ["4  Wait", &"wait"]]:
		var button := DemoTheme.button(entry[0])
		button.custom_minimum_size = Vector2(204, 48)
		if entry[1] == &"attack":
			button.icon = preload("res://assets/ui/attack_icons/ranged.webp")
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 28)
		button.pressed.connect(_choose_action.bind(entry[1]))
		_action_grid.add_child(button)
		_buttons.append(button)
		_action_buttons[entry[1]] = button
	_row_controls = VBoxContainer.new()
	column.add_child(_row_controls)
	for row in range(3):
		var line := HBoxContainer.new()
		_row_controls.add_child(line)
		var label := DemoTheme.label("Row %d" % (row + 1), 32)
		label.custom_minimum_size.x = 80
		line.add_child(label)
		for direction in [-1, 1]:
			var button := DemoTheme.button("<  Left" if direction < 0 else "Right  >")
			button.custom_minimum_size = Vector2(148, 38)
			button.pressed.connect(_preview_shift.bind(row, direction))
			line.add_child(button)
			_buttons.append(button)
			_shift_buttons.append({"button": button, "row": row, "direction": direction})
	_confirm = DemoTheme.button("Confirm Shift  /  Enter")
	_confirm.pressed.connect(_confirm_shift)
	column.add_child(_confirm)
	_buttons.append(_confirm)
	_cancel = DemoTheme.button("Back to actions  /  Esc")
	_cancel.pressed.connect(_reset_selection)
	column.add_child(_cancel)
	_buttons.append(_cancel)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	var retry := DemoTheme.button("Retry encounter")
	retry.custom_minimum_size.x = 204
	retry.pressed.connect(retry_encounter)
	bottom.add_child(retry)
	_buttons.append(retry)
	var back := DemoTheme.button("Return to forest")
	back.custom_minimum_size.x = 204
	back.pressed.connect(request_return)
	bottom.add_child(back)
	_buttons.append(back)
	_tutorial_panel = PanelContainer.new()
	_tutorial_panel.position = Vector2(32, 730)
	_tutorial_panel.size = Vector2(1216, 124)
	_tutorial_panel.add_theme_stylebox_override("panel", DemoTheme.panel(Color(0.065, 0.055, 0.045, 0.72)))
	add_child(_tutorial_panel)
	var guidance := HBoxContainer.new()
	guidance.add_theme_constant_override("separation", 20)
	_tutorial_panel.add_child(guidance)
	_tutorial_text = DemoTheme.label("", 32, DemoTheme.GOLD)
	_tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guidance.add_child(_tutorial_text)
	_tutorial_button = DemoTheme.button("Skip tutorial")
	_tutorial_button.custom_minimum_size.x = 232
	_tutorial_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tutorial_button.pressed.connect(skip_tutorial)
	guidance.add_child(_tutorial_button)

func _health_bar(at: Vector2, maximum: int, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = at
	bar.size = Vector2(264, 10)
	bar.max_value = maximum
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", DemoTheme.panel(Color("30291f"), Color("30291f")))
	bar.add_theme_stylebox_override("fill", DemoTheme.panel(color, color))
	add_child(bar)
	return bar

func _update_stats(state: Dictionary) -> void:
	_arthur_label.text = "ARTHUR   %d / %d" % [state.arthur_hp, state.arthur_max_hp]
	_scar_label.text = "SCAR   %d / %d" % [state.scar_hp, state.scar_max_hp]
	_arthur_bar.value = state.arthur_hp
	_scar_bar.value = state.scar_hp

func _update_ui(state: Dictionary) -> void:
	_update_stats(state)
	_round_label.text = "ROUND %02d   /   %s   /   %s" % [state.round, "COLUMN SHOT" if state.warning_pattern == &"column" else "WIDE BARRAGE", "ONE STEP AVAILABLE" if state.can_move else "STEP USED"]
	if state.outcome == &"victory":
		_description.text = "SCAR DISABLED\nYou shifted the battlefield, not the warning. Retry to experiment, or return to the forest."
		_action_grid.hide()
	elif state.outcome == &"defeat":
		_description.text = "ARTHUR DOWN\nA shot costs 2 HP. Retry: move once, then Shift to escape the wide barrage."
		_action_grid.hide()
	else:
		_description.text = "Scar marks one column. Step aside, then fire if you share a row." if state.warning_pattern == &"column" else "Wide barrage: three locked columns. A step plus a Shift can carry you beyond them."

func _set_buttons_disabled(value: bool) -> void:
	for button in _buttons:
		button.disabled = value

func _reset_selection() -> void:
	_selection = &"normal"
	_selected_row = -1
	_board.clear_preview()
	_row_controls.hide()
	_confirm.hide()
	_cancel.hide()
	_action_grid.visible = _rules.get_state().outcome == &"active"

func _choose_action(action: StringName) -> void:
	if _busy or _rules.get_state().outcome != &"active":
		return
	if _tutorial != null and action != _tutorial.get_state().action:
		_description.text = _tutorial.get_state().instruction
		return
	if action == &"shift":
		_selection = &"shift"
		_action_grid.hide()
		_row_controls.show()
		_cancel.show()
		_description.text = "Choose a row and direction. Rings preview actor destinations; the warning stays fixed."
	elif action == &"claim":
		_selection = &"claim"
		_description.text = "Click one adjacent, empty Scar-owned tile. Claim costs the action and deals no damage."
	else:
		await perform(action)

func _preview_shift(row: int, direction: int) -> void:
	if _busy:
		return
	_selected_row = row
	_selected_direction = direction
	_board.preview_shift(row, direction)
	_confirm.show()
	_description.text = "Preview: row %d, one cell %s. Actors and territory wrap together. Confirm to spend the action." % [row + 1, "left" if direction < 0 else "right"]

func _confirm_shift() -> void:
	if _selected_row >= 0:
		await perform(&"shift", {"row": _selected_row, "direction": _selected_direction})

func _on_cell_selected(cell: Vector2i) -> void:
	if _selection == &"claim":
		await perform(&"claim", {"cell": cell})
	elif _selection == &"normal":
		await perform(&"move", {"cell": cell})

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var directions := {KEY_A: Vector2i.LEFT, KEY_LEFT: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_RIGHT: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_UP: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_DOWN: Vector2i.DOWN}
	if directions.has(key):
		await perform(&"move", {"cell": _rules.get_state().arthur_cell + directions[key]})
	elif key == KEY_E and _tutorial != null and _tutorial.get_state().step == &"complete":
		skip_tutorial()
	elif key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		_choose_action([&"attack", &"claim", &"shift", &"wait"][key - KEY_1])
	elif key == KEY_ENTER and _selection == &"shift":
		_confirm_shift()
	elif key == KEY_ESCAPE:
		_reset_selection()
	else:
		return
	get_viewport().set_input_as_handled()
