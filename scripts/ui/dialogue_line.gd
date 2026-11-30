class_name DialogueLine
extends Resource

@export var speaker := "Arthur"
@export_enum("normal", "angry", "tired", "scold", "surprised", "flattered") var expression := "normal"
@export var page_expressions := PackedStringArray()
@export_multiline var text := ""
# Zero keeps ordinary dialogue unchanged. Blank lines mark stanza boundaries.
@export_range(0, 12) var lines_per_page := 0
