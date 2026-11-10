extends SceneTree

var failed := false

func _initialize() -> void:
	var battle = load("res://scripts/combat/battle_rules.gd").new()
	if not battle.has_method(&"preview_command"):
		push_error("FAIL: Battle commands can be previewed without spending the action")
		quit(1)
		return
	var starting: Dictionary = battle.get_state()
	var dangerous: Dictionary = battle.preview_command(&"attack")
	expect(dangerous.accepted and dangerous.predicted_damage == 2, "Attacking inside the locked column predicts two damage")
	expect(battle.get_state() == starting, "Previewing an action leaves HP, round, warnings, and movement unchanged")
	battle.command(&"attack")
	expect(battle.get_state().arthur_hp == 4, "Confirming the warned-about attack deals exactly the predicted damage")
	battle.reset()
	battle.command(&"move", {"cell": Vector2i(0, 1)})
	var safe: Dictionary = battle.preview_command(&"attack")
	expect(safe.accepted and safe.predicted_damage == 0, "Moving out of the fixed warning makes Attack safe")
	battle.command(&"shift", {"row": 1, "direction": -1})
	var wrapped: Dictionary = battle.get_state()
	expect(wrapped.warning_columns == [5, 0], "The two-column barrage wraps at the edge")
	expect(battle.preview_command(&"shift", {"row": 1, "direction": -1}).predicted_damage == 0, "The preview handles a safe Shift away from a wrapped barrage")
	expect(battle.get_state() == wrapped, "Shift previews cannot mutate tile ownership, actors, or warnings")
	expect(not battle.preview_command(&"shift", {"row": 99, "direction": -1}).accepted, "An illegal action is rejected rather than falsely labeled safe")
	battle.reset()
	for step in [[&"move", {"cell": Vector2i(2, 1)}], [&"attack", {}], [&"shift", {"row": 1, "direction": -1}], [&"move", {"cell": Vector2i(0, 1)}], [&"attack", {}], [&"shift", {"row": 1, "direction": -1}], [&"move", {"cell": Vector2i(4, 1)}], [&"attack", {}], [&"shift", {"row": 1, "direction": -1}]]:
		expect(battle.command(step[0], step[1]).accepted, "The one-Shift escape route remains legal")
	var lethal: Dictionary = battle.preview_command(&"attack")
	expect(lethal.predicted_damage == 0 and lethal.after.outcome == &"victory", "A finishing blow is Safe because it cancels Scar's retaliation")
	expect(battle.get_state().scar_hp == 2, "A lethal preview still deals no actual damage before confirmation")
	if not failed:
		print("PASS: Non-mutating battle consequence preview.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
