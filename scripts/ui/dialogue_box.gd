extends Control

signal finished
signal opened
signal line_presented(line: DialogueLine)

@export_range(1.0, 120.0) var characters_per_second := 48.0
@export var context_hint := ""
@export var inline_portrait := true
@export_range(144.0, 280.0) var box_height := 144.0
@export_range(0.06, 0.3) var blip_interval := 0.1

const BLIPS := {
	"Ker": preload("res://assets/cavepave/audio_update/ui/ui_kerblip.wav"),
	"Scar": preload("res://assets/cavepave/audio_update/ui/ui_scarblip.wav"),
	"Raze": preload("res://assets/cavepave/audio_update/ui/ui_razeblip.wav"),
}
const TEXT_BLIP = preload("res://assets/cavepave/audio_update/ui/ui_textbilp.wav")
var _blip: AudioStreamPlayer
var _blip_remaining := 0.0

var _lines: Array[DialogueLine] = []
var _index := 0
var _revealed := 0.0
@onready var _speaker: Label = %Speaker
@onready var _text: RichTextLabel = %Body
@onready var _hint: Label = %ContinueHint
@onready var _continue: Button = %ContinueButton
var _touch_controls := false
var _portrait: TextureRect

func _ready() -> void:
	_blip = AudioStreamPlayer.new()
	_blip.name = "DialogueBlip"
	_blip.volume_db = 3.0
	add_child(_blip)
	$DockBacking.offset_top = -box_height
	$Panel.offset_top = -box_height + 10
	_portrait = TextureRect.new()
	_portrait.position = Vector2(62, 24)
	_portrait.size = Vector2(76, 76)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)
	%ContextHint.text = context_hint
	%ContextHint.visible = not context_hint.is_empty()
	_continue.pressed.connect(advance)
	_touch_controls = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_update_controls()
	visible = false
	set_process(false)

func open(lines: Array[DialogueLine]) -> void:
	_blip.stop()
	_lines.clear()
	for line in lines:
		if line.lines_per_page == 0:
			_lines.append(line.duplicate())
			continue
		var page := PackedStringArray()
		var page_index := 0
		for verse_line in line.text.split("\n"):
			if verse_line.is_empty():
				if not page.is_empty():
					_append_page(line, page, page_index)
					page_index += 1
				page.clear()
				continue
			page.append(verse_line)
			if page.size() == line.lines_per_page:
				_append_page(line, page, page_index)
				page_index += 1
				page.clear()
		_append_page(line, page, page_index)
	_index = 0
	if _lines.is_empty():
		visible = false
		set_process(false)
		finished.emit()
		return
	visible = true
	set_process(true)
	opened.emit()
	_show_line()

func _append_page(source: DialogueLine, verses: PackedStringArray, page_index: int) -> void:
	if verses.is_empty():
		return
	var page: DialogueLine = source.duplicate()
	page.text = "\n".join(verses)
	if page_index < source.page_expressions.size():
		page.expression = source.page_expressions[page_index]
	_lines.append(page)

func advance() -> bool:
	if not is_active():
		return false
	_blip.stop()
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
	var line := _lines[_index]
	_blip.stop()
	_blip.stream = BLIPS.get(line.speaker, TEXT_BLIP)
	_blip_remaining = 0.0
	_speaker.text = line.speaker
	var portraits := {"Ker": "ker_sprites/ker_normal.png", "Haze": "haze_sprites/haze_normal.png", "Thrantis": "thrantis_normal.png"}
	_portrait.texture = load("res://assets/cavepave/talking_sprites/" + portraits[line.speaker]) if portraits.has(line.speaker) else null
	_portrait.visible = inline_portrait and _portrait.texture != null
	_text.text = line.text
	_text.visible_characters = 0
	_revealed = 0.0
	line_presented.emit(line)

func _process(delta: float) -> void:
	var before := _text.visible_characters
	_revealed = minf(_text.text.length(), _revealed + characters_per_second * delta)
	_text.visible_characters = int(_revealed)
	_blip_remaining = maxf(0.0, _blip_remaining - delta)
	# One monophonic syllable per interval, not one stacked voice per glyph.
	var added := _text.text.substr(before, maxi(0, _text.visible_characters - before))
	if _blip_remaining <= 0.0 and not added.strip_edges().is_empty():
		_blip.play()
		_blip_remaining = blip_interval

func _exit_tree() -> void:
	_blip.stop()
	_blip.stream = null

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not _touch_controls:
		_touch_controls = true
		_update_controls()

func _update_controls() -> void:
	_hint.visible = not _touch_controls
	_continue.visible = _touch_controls
