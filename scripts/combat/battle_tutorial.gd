extends RefCounted

const STEPS := [
	{"step": &"move", "lesson": 1, "title": "1/3  STEP OUT OF DANGER", "instruction": "Scar will hit every tile in the ! column. Press D / right, or tap the gold STEP tile.", "action": &"move", "arguments": {"cell": Vector2i(2, 1)}, "target": Vector2i(2, 1)},
	{"step": &"attack", "lesson": 2, "title": "2/3  ATTACK AND CHECK THE PREVIEW", "instruction": "You share Scar's row. Choose 1 Attack. Safe means Scar's shot will miss. Confirm to fire.", "action": &"attack", "arguments": {}, "target": Vector2i(-1, -1)},
	{"step": &"shift", "lesson": 3, "title": "3/3  ONE SHIFT ESCAPES", "instruction": "No step needed. Choose 2 Shift, Row 2, Left. Check Safe, then confirm. The ! columns stay fixed.", "action": &"shift", "arguments": {"row": 1, "direction": -1}, "target": Vector2i(-1, -1)},
	{"step": &"complete", "lesson": 3, "title": "GUIDE COMPLETE", "instruction": "Keep going in this fight. Check the consequence before confirming each action.", "action": &"", "arguments": {}, "target": Vector2i(-1, -1)},
]

var _index := 0

func get_state() -> Dictionary:
	var state: Dictionary = STEPS[_index].duplicate(true)
	state.active = true
	return state

func rejection_reason(action: StringName, arguments: Dictionary) -> String:
	var step: Dictionary = STEPS[_index]
	if action != step.action:
		return step.instruction
	for key in step.arguments:
		if arguments.get(key) != step.arguments[key]:
			return step.instruction
	return ""

func advance() -> void:
	_index = mini(_index + 1, STEPS.size() - 1)
