extends Control

signal finished

const DemoTheme = preload("res://scripts/ui/demo_theme.gd")

@export_range(1.0, 120.0) var characters_per_second := 48.0

var _lines: Array = []
var _index := 0
var _revealed := 0.0
var _speaker: Label
var _text: RichTextLabel
var _hint: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 64
	panel.offset_right = -64
	panel.offset_top = -218
	panel.offset_bottom = -26
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", DemoTheme.panel(Color(0.065, 0.055, 0.045, 0.68), Color(0.95, 0.7, 0.37, 0.65)))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	_speaker = DemoTheme.label("", 21, DemoTheme.GOLD)
	column.add_child(_speaker)
	_text = RichTextLabel.new()
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("normal_font", DemoTheme.FONT)
	_text.add_theme_font_size_override("normal_font_size", 48)
	_text.add_theme_color_override("default_color", DemoTheme.PAPER)
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_text)
	_hint = DemoTheme.label("", 14, DemoTheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_hint)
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
		_hint.text = "E / Enter / Space   continue"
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
	_hint.text = "E / Enter / Space   reveal line"

func _process(delta: float) -> void:
	_revealed = minf(_text.text.length(), _revealed + characters_per_second * delta)
	_text.visible_characters = int(_revealed)
	if _text.visible_characters >= _text.text.length():
		_hint.text = "E / Enter / Space   continue"
