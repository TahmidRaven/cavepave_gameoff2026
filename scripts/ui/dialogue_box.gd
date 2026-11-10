extends Control

signal finished

const DemoTheme = preload("res://scripts/ui/demo_theme.gd")

@export_range(1.0, 120.0) var characters_per_second := 48.0
@export var context_hint := ""

var _lines: Array = []
var _index := 0
var _revealed := 0.0
var _speaker: Label
var _text: RichTextLabel
var _hint: Label
var _continue: Button
var _touch_controls := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 32
	panel.offset_right = -32
	panel.offset_top = -134
	panel.offset_bottom = -10
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := DemoTheme.panel(Color(0.065, 0.055, 0.045, 0.6), Color(0.95, 0.7, 0.37, 0.65))
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	row.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	_speaker = DemoTheme.label("", 32, DemoTheme.GOLD)
	header.add_child(_speaker)
	if not context_hint.is_empty():
		var controls := DemoTheme.label(context_hint, 32, Color.WHITE)
		controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		header.add_child(controls)
	_text = RichTextLabel.new()
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("normal_font", DemoTheme.FONT)
	_text.add_theme_font_size_override("normal_font_size", 32)
	_text.add_theme_color_override("default_color", DemoTheme.PAPER)
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_text)
	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x = 176
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(actions)
	_hint = DemoTheme.label("E  Continue", 32, DemoTheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actions.add_child(_hint)
	_continue = DemoTheme.button("Continue")
	_continue.custom_minimum_size = Vector2(176, 52)
	_continue.pressed.connect(advance)
	actions.add_child(_continue)
	_touch_controls = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_update_controls()
	visible = false
	set_process(false)

func open(lines: Array) -> void:
	_lines = lines.duplicate(true)
	_index = 0
	if _lines.is_empty():
		finished.emit()
		return
	visible = true
	set_process(true)
	_show_line()

func advance() -> bool:
	if not is_active():
		return false
	if _text.visible_characters < _text.text.length():
		_revealed = _text.text.length()
		_text.visible_characters = int(_revealed)
		return true
	_index += 1
	if _index >= _lines.size():
		visible = false
		set_process(false)
		finished.emit()
	else:
		_show_line()
	return true

func is_active() -> bool:
	return visible and _index < _lines.size()

func get_current_text() -> String:
	return _text.text.left(maxi(0, _text.visible_characters)) if is_active() else ""

func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	_speaker.text = line.get("speaker", "Arthur")
	_text.text = line.get("text", "")
	_text.visible_characters = 0
	_revealed = 0.0

func _process(delta: float) -> void:
	_revealed = minf(_text.text.length(), _revealed + characters_per_second * delta)
	_text.visible_characters = int(_revealed)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not _touch_controls:
		_touch_controls = true
		_update_controls()

func _update_controls() -> void:
	_hint.visible = not _touch_controls
	_continue.visible = _touch_controls
