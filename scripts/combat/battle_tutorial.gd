extends RefCounted

const STEPS := [
	{"step": &"move", "lesson": 1, "title": "1/3  STEP OUT OF DANGER", "instruction": "The ! column is locked. Press D / right, or click the gold STEP tile.", "action": &"move", "arguments": {"cell": Vector2i(2, 1)}, "target": Vector2i(2, 1)},
	{"step": &"attack", "lesson": 2, "title": "2/3  FIRE IN THE SAME ROW", "instruction": "You are safe and lined up with Scar. Press 1 or choose Attack. Scar then fires at the old warning.", "action": &"attack", "arguments": {}, "target": Vector2i(-1, -1)},
	{"step": &"move_for_shift", "lesson": 3, "title": "3/3  ESCAPE THE WIDE BARRAGE", "instruction": "Three columns are threatened. First press A / left, or click STEP. Then we will Shift farther left.", "action": &"move", "arguments": {"cell": Vector2i(1, 1)}, "target": Vector2i(1, 1)},
	{"step": &"shift", "lesson": 3, "title": "3/3  MOVE THE FIELD, NOT THE WARNING", "instruction": "Choose 3 Shift, Row 2, Left, then confirm. Arthur and the tiles move; the ! columns stay fixed.", "action": &"shift", "arguments": {"row": 1, "direction": -1}, "target": Vector2i(-1, -1)},
	{"step": &"complete", "lesson": 3, "title": "PRACTICE COMPLETE  /  E TO START FIGHT", "instruction": "You escaped! Shift used your action instead of attacking. Optional: Claim opens an empty adjacent enemy tile for next round.", "action": &"", "arguments": {}, "target": Vector2i(-1, -1)},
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
