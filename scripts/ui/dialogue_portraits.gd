extends Control

const ROOT := "res://assets/cavepave/talking_sprites/"
const PORTRAITS := {
	"Arthur": {"normal": "arthur_talking_sprite.png"},
	"Ker": {"normal": "ker_sprites/ker_normal.png", "scold": "ker_sprites/ker_scold.png", "surprised": "ker_sprites/ker_surprised.png"},
	"Haze": {"normal": "haze_sprites/haze_normal.png", "angry": "haze_sprites/haze_angry.png", "tired": "haze_sprites/haze_tired.png"},
	"Thrantis": {"normal": "thrantis_normal.png", "angry": "thrantis_angry.png", "flattered": "thrantis_flattered.png"},
	"Ratsman": {"normal": "ratsman.png"},
	"Wabbles": {"normal": "wabbles.png"},
	"Villager one": {"normal": "npc_1.png"},
	"Villager two": {"normal": "npc_2.png"},
}

@export var dialogue_path: NodePath = ^"../DialogueDock/DialogueBox"
@export var textbox_height := 200.0
@export var portrait_height := 520.0

var _speaker := ""
var _expression := "normal"
var _partner := ""
var _textures: Dictionary[String, AtlasTexture] = {}
@onready var _dialogue: Control = get_node(dialogue_path)
@onready var _arthur: TextureRect = $Arthur
@onready var _other: TextureRect = $Other

func _ready() -> void:
	_dialogue.opened.connect(_begin)
	_dialogue.line_presented.connect(_present)
	_dialogue.finished.connect(_end)
	resized.connect(_layout_portraits)
	hide()

func _begin() -> void:
	_partner = ""
	_arthur.texture = null
	_other.texture = null

func _end() -> void:
	_speaker = ""
	_partner = ""
	_arthur.texture = null
	_other.texture = null
	hide()

func _present(line: DialogueLine) -> void:
	_speaker = line.speaker
	_expression = line.expression
	if not PORTRAITS.has(_speaker):
		# Narration/field notes get the text box, not an unrelated talking face.
		hide()
		return
	_arthur.texture = _texture("Arthur", line.expression if _speaker == "Arthur" else "normal")
	if _speaker != "Arthur":
		_partner = _speaker
		_other.texture = _texture(_speaker, line.expression)
	_arthur.visible = true
	_other.visible = not _partner.is_empty()
	_arthur.modulate = Color.WHITE if _speaker == "Arthur" else Color(0.55, 0.58, 0.65, 0.88)
	_other.modulate = Color.WHITE if _speaker == _partner else Color(0.55, 0.58, 0.65, 0.88)
	_layout_portraits()
	show()

func _texture(speaker: String, expression: String) -> AtlasTexture:
	var variants: Dictionary = PORTRAITS[speaker]
	var path: String = ROOT + variants.get(expression, variants.normal)
	if not _textures.has(path):
		var texture := load(path) as Texture2D
		var cropped := AtlasTexture.new()
		cropped.atlas = texture
		# Normalize transparent canvas margins without changing artist PNG bytes.
		cropped.region = Rect2(texture.get_image().get_used_rect())
		_textures[path] = cropped
	return _textures[path]

func _layout_portraits() -> void:
	var height := minf(portrait_height, size.y * 0.66)
	var baseline := size.y - textbox_height + textbox_height * 0.55
	for item in [[_arthur, 0.24], [_other, 0.76]]:
		var portrait: TextureRect = item[0]
		if portrait == null or portrait.texture == null:
			continue
		var native := portrait.texture.get_size()
		var scale_factor := minf(height / native.y, size.x * 0.46 / native.x)
		portrait.size = native * scale_factor
		portrait.position = Vector2(size.x * item[1] - portrait.size.x * 0.5, baseline - portrait.size.y)

func get_state() -> Dictionary:
	return {"active": visible, "speaker": _speaker, "expression": _expression, "partner": _partner,
		"arthur_active": _arthur.modulate == Color.WHITE, "other_active": _other.modulate == Color.WHITE,
		"arthur_texture": _arthur.texture.atlas.resource_path if _arthur.texture != null else "",
		"other_texture": _other.texture.atlas.resource_path if _other.texture != null else ""}
