extends RefCounted

const STEPS := [
	{"step": &"move", "lesson": 1, "title": "Step", "instruction": "Scar shoots the red strip. Step right onto the gold tile (D / right).", "action": &"move", "arguments": {"cell": Vector2i(2, 1)}, "target": Vector2i(2, 1)},
	{"step": &"attack", "lesson": 2, "title": "Attack", "instruction": "You are outside the red strip. Choose Attack (1).", "action": &"attack", "arguments": {}, "target": Vector2i(-1, -1)},
	{"step": &"shift", "lesson": 3, "title": "Shift", "instruction": "Now slide your whole row out of danger. Choose Shift (2).", "action": &"shift", "arguments": {"row": 1, "direction": -1}, "target": Vector2i(-1, -1)},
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
