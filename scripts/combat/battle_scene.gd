extends Control

signal return_requested(outcome: StringName)
signal tutorial_finished
signal action_finished

const Rules = preload("res://scripts/combat/battle_rules.gd")
const BoardView = preload("res://scripts/combat/battle_board_view.gd")
const DemoTheme = preload("res://scripts/ui/demo_theme.gd")
const Tutorial = preload("res://scripts/combat/battle_tutorial.gd")
const ACTIONS := [&"attack", &"shift", &"wait"]

@export_range(0.25, 30.0) var presentation_speed := 1.0

var _rules = Rules.new()
var _board: Control
var _busy := false
var _selection: StringName = &"normal"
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
var _feedback_panel: PanelContainer
var _tutorial_text: Label
var _tutorial_button: Button
var _forecast_label: Label
var _confirmation_risk: Label
var _title_label: Label
var _action_buttons: Dictionary = {}
var _shift_buttons: Array[Dictionary] = []
var _tutorial_skip_requested := false
var _pending_action: StringName = &""
var _pending_arguments: Dictionary = {}
var _action_preview: Dictionary = {}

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
	_feedback_panel.show()
	_title_label.text = "SHIFT / ARTHUR vs SCAR"
	_rules.reset()
	_set_buttons_disabled(false)
	_reset_selection()
	_board.reset_presentation()
	_board.highlight_cell(Vector2i(-1, -1))
	_board.show_state(_rules.get_state())
	_board.prepare_scar()
	_update_ui(_rules.get_state())
	_update_tutorial()
	return true

func start_coached_battle() -> bool:
	if not start_battle():
		return false
	_tutorial = Tutorial.new()
	_tutorial_button.text = "Skip guide"
	_update_tutorial()
	return true

func get_tutorial_state() -> Dictionary:
	return _tutorial.get_state() if _tutorial != null else {"active": false}

func retry_encounter() -> bool:
	return start_coached_battle() if _tutorial != null else start_battle()

func skip_tutorial() -> bool:
	if _tutorial == null or _tutorial_skip_requested:
		return false
	if _busy:
		_tutorial_skip_requested = true
		_tutorial_button.disabled = true
		_tutorial_button.text = "Skipping guide..."
		await action_finished
	_finish_tutorial()
	return true

func _finish_tutorial() -> void:
	if _tutorial == null:
		return
	_tutorial = null
	_tutorial_skip_requested = false
	_set_buttons_disabled(false)
	_board.highlight_cell(Vector2i(-1, -1))
	_update_tutorial()
	_refresh_preview()
	tutorial_finished.emit()

func get_state() -> Dictionary:
	return _rules.get_state()

func get_available_actions() -> Array:
	return ACTIONS.duplicate()

func get_action_preview() -> Dictionary:
	return _action_preview.duplicate(true)

func request_return() -> bool:
	if _busy:
		return false
	_tutorial = null
	_reset_selection()
	_update_tutorial()
	return_requested.emit(_rules.get_state().outcome)
	return true

func perform(action: StringName, arguments: Dictionary = {}) -> Dictionary:
	if _busy:
		return {"accepted": false, "reason": "Wait for the current action to finish."}
	if action != &"move" and not ACTIONS.has(action):
		return {"accepted": false, "reason": "That action is not available in this encounter.", "after": _rules.get_state()}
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
	_forecast_label.text = "Resolving action..."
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
		if _tutorial.get_state().step == &"complete":
			_finish_tutorial()
	_update_ui(result.after)
	_update_tutorial()
	action_finished.emit()
	return result

func _update_tutorial() -> void:
	_tutorial_text.visible = _tutorial != null
	_tutorial_button.visible = _tutorial != null
	if _tutorial == null:
		return
	var lesson: Dictionary = _tutorial.get_state()
	_tutorial_text.text = lesson.title
	if _pending_action == &"":
		_description.text = lesson.instruction
	_board.highlight_cell(lesson.target)
	_tutorial_button.text = "Skip guide"
	for action in _action_buttons:
		_action_buttons[action].disabled = action != lesson.action
	for entry in _shift_buttons:
		var reason: String = _tutorial.rejection_reason(&"shift", {"row": entry.row, "direction": entry.direction})
		entry.button.disabled = not reason.is_empty()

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
	var help := DemoTheme.label("WASD/arrows: step | 1 Attack  2 Shift  3 Wait", 32)
	help.position = Vector2(46, 622)
	add_child(help)
	var note := DemoTheme.label("One Shift can escape. Check the preview before acting.", 32, DemoTheme.GOLD)
	note.position = Vector2(46, 652)
	add_child(note)
	var panel := PanelContainer.new()
	panel.position = Vector2(762, 126)
	panel.size = Vector2(470, 548)
	panel.add_theme_stylebox_override("panel", DemoTheme.panel(Color(0.08, 0.065, 0.05, 0.94)))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(DemoTheme.label("TACTICAL ORDERS", 32, DemoTheme.GOLD))
	_description = DemoTheme.label("", 32)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(420, 112)
	column.add_child(_description)
	_action_grid = GridContainer.new()
	_action_grid.columns = 1
	_action_grid.add_theme_constant_override("h_separation", 10)
	_action_grid.add_theme_constant_override("v_separation", 10)
	column.add_child(_action_grid)
	for index in range(ACTIONS.size()):
		var action: StringName = ACTIONS[index]
		var button := DemoTheme.button("%d  %s" % [index + 1, String(action).capitalize()])
		button.custom_minimum_size = Vector2(204, 48)
		if action == &"attack":
			button.icon = preload("res://assets/ui/attack_icons/ranged.webp")
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 28)
		button.pressed.connect(_choose_action.bind(action))
		_action_grid.add_child(button)
		_buttons.append(button)
		_action_buttons[action] = button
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
	_confirmation_risk = DemoTheme.label("", 32)
	_confirmation_risk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_confirmation_risk)
	_confirm = DemoTheme.button("Confirm action  /  Enter")
	_confirm.pressed.connect(_confirm_action)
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
	_feedback_panel = PanelContainer.new()
	_feedback_panel.position = Vector2(32, 730)
	_feedback_panel.size = Vector2(1216, 124)
	_feedback_panel.add_theme_stylebox_override("panel", DemoTheme.panel(Color(0.065, 0.055, 0.045, 0.72)))
	add_child(_feedback_panel)
	var guidance := HBoxContainer.new()
	guidance.add_theme_constant_override("separation", 20)
	_feedback_panel.add_child(guidance)
	var feedback_text := VBoxContainer.new()
	feedback_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feedback_text.alignment = BoxContainer.ALIGNMENT_CENTER
	feedback_text.add_theme_constant_override("separation", 8)
	guidance.add_child(feedback_text)
	_tutorial_text = DemoTheme.label("", 32, DemoTheme.GOLD)
	_tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_text.add_child(_tutorial_text)
	_forecast_label = DemoTheme.label("", 32)
	_forecast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_text.add_child(_forecast_label)
	_tutorial_button = DemoTheme.button("Skip guide")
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
		_description.text = "ARTHUR DOWN\nA shot costs 2 HP. Retry, then check Safe before confirming each action."
		_action_grid.hide()
	else:
		_description.text = "Scar marks one column. Step aside, then preview Attack." if state.warning_pattern == &"column" else "Two columns are locked. One Shift can carry you clear. Choose your row and check Safe."
	_refresh_preview()

func _set_buttons_disabled(value: bool) -> void:
	for button in _buttons:
		button.disabled = value

func _reset_selection() -> void:
	_selection = &"normal"
	_pending_action = &""
	_pending_arguments = {}
	_action_preview = {}
	_board.clear_preview()
	_row_controls.hide()
	_confirm.hide()
	_confirmation_risk.hide()
	_cancel.hide()
	_action_grid.visible = _rules.get_state().outcome == &"active"
	_refresh_preview()

func _choose_action(action: StringName) -> void:
	if _busy or _rules.get_state().outcome != &"active":
		return
	if _tutorial != null and action != _tutorial.get_state().action:
		_description.text = _tutorial.get_state().instruction
		return
	_reset_selection()
	if action == &"shift":
		_selection = &"shift"
		_action_grid.hide()
		_row_controls.show()
		_cancel.show()
		_description.text = "Choose a row and direction. Rings preview actor destinations; the warning stays fixed."
	else:
		_description.text = "%s selected. Check the consequence below, then confirm or cancel." % String(action).capitalize()
		_action_grid.hide()
		_cancel.show()
		_select_pending_action(action)

func _preview_shift(row: int, direction: int) -> void:
	if _busy:
		return
	_board.preview_shift(row, direction)
	_select_pending_action(&"shift", {"row": row, "direction": direction})
	_description.text = "Preview: row %d, one cell %s. Actors and territory wrap together. Confirm to spend the action." % [row + 1, "left" if direction < 0 else "right"]

func _select_pending_action(action: StringName, arguments: Dictionary = {}) -> void:
	_pending_action = action
	_pending_arguments = arguments.duplicate(true)
	_confirm.text = "Confirm %s  /  Enter" % String(action).capitalize()
	_confirm.show()
	_confirmation_risk.show()
	_refresh_preview()

func _refresh_preview() -> void:
	if _pending_action == &"":
		_action_preview = {}
		var outcome: StringName = _rules.get_state().outcome
		_forecast_label.text = "Choose an action to see if it is safe." if outcome == &"active" else String(outcome).capitalize()
		_forecast_label.add_theme_color_override("font_color", DemoTheme.PAPER)
		return
	var forecast: Dictionary = _rules.preview_command(_pending_action, _pending_arguments)
	var text: String = forecast.reason if not forecast.accepted else ("Safe" if forecast.predicted_damage == 0 else "Arthur will take %d damage." % forecast.predicted_damage)
	_action_preview = {"action": _pending_action, "arguments": _pending_arguments.duplicate(true), "accepted": forecast.accepted, "predicted_damage": forecast.predicted_damage, "label": text}
	for label in [_forecast_label, _confirmation_risk]:
		label.text = text
		label.add_theme_color_override("font_color", DemoTheme.FRIEND if forecast.accepted and forecast.predicted_damage == 0 else DemoTheme.DANGER)
	_confirm.disabled = not forecast.accepted

func _confirm_action() -> void:
	if _pending_action != &"" and _action_preview.get("accepted", false):
		await perform(_pending_action, _pending_arguments.duplicate(true))

func _on_cell_selected(cell: Vector2i) -> void:
	if _selection == &"normal":
		await perform(&"move", {"cell": cell})

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var directions := {KEY_A: Vector2i.LEFT, KEY_LEFT: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_RIGHT: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_UP: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_DOWN: Vector2i.DOWN}
	if directions.has(key):
		await perform(&"move", {"cell": _rules.get_state().arthur_cell + directions[key]})
	elif key in [KEY_1, KEY_2, KEY_3]:
		_choose_action(ACTIONS[key - KEY_1])
	elif key == KEY_ENTER and _pending_action != &"":
		_confirm_action()
	elif key == KEY_ESCAPE:
		_reset_selection()
	else:
		return
	get_viewport().set_input_as_handled()
