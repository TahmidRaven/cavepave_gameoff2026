class_name DialogueLine
extends Resource

@export var speaker := "Arthur"
@export_multiline var text := ""
# Zero keeps ordinary dialogue unchanged. Blank lines mark stanza boundaries.
@export_range(0, 12) var lines_per_page := 0
