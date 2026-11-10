extends SceneTree

var failed := false

func _initialize() -> void:
	var path := "res://scripts/combat/battle_rules.gd"
	if not ResourceLoader.exists(path):
		push_error("FAIL: The battle-command interface is available")
		quit(1)
		return
	var battle = load(path).new()
	var initial: Dictionary = battle.get_state()
	expect(initial.size == Vector2i(6, 3), "The demonstration starts on the approved shared board")
	expect(initial.arthur_cell == Vector2i(1, 1), "Arthur starts inside his territory")
	expect(battle.command(&"move", {"cell": Vector2i(2, 1)}).accepted, "Arthur can take one friendly orthogonal step")
	expect(battle.get_state().arthur_cell == Vector2i(2, 1), "Accepted movement changes Arthur's cell")
	battle.reset()
	var attack: Dictionary = battle.command(&"attack")
	expect(attack.accepted, "Arthur can fire at Scar in the same row")
	if not attack.accepted:
		quit(1)
		return
	var after_attack: Dictionary = battle.get_state()
	expect(after_attack.scar_hp == 6, "One ranged hit deals two damage")
	expect(after_attack.arthur_hp == 4, "Scar retaliates against the fixed threatened column")
	expect(after_attack.round == 2 and after_attack.warning_columns == [1, 2], "The first-encounter barrage announces two adjacent columns")
	battle.reset()
	battle.command(&"move", {"cell": Vector2i(0, 1)})
	var shift: Dictionary = battle.command(&"shift", {"row": 1, "direction": -1})
	expect(shift.accepted, "Arthur can spend his action shifting any row")
	if not shift.accepted:
		quit(1)
		return
	var shifted: Dictionary = battle.get_state()
	expect(shifted.arthur_cell == Vector2i(5, 1) and shifted.scar_cell == Vector2i(3, 1), "Actors travel simultaneously, including wrapping at the edge")
	expect(shifted.tile_ids[1] == [7, 8, 9, 10, 11, 6], "The selected row's actual tiles wrap")
	expect(shifted.ownership[1] == [0, 0, 1, 1, 1, 0], "Ownership travels with its tile")
	expect(shifted.tile_ids[0] == [0, 1, 2, 3, 4, 5], "Other rows remain unchanged")
	expect(shift.events[1].columns == [1] and shifted.arthur_hp == 6, "Scar fires at its fixed warning, not at the shifted tiles")
	battle.reset()
	battle.command(&"move", {"cell": Vector2i(2, 1)})
	var claim: Dictionary = battle.command(&"claim", {"cell": Vector2i(3, 1)})
	expect(claim.accepted, "Arthur can claim adjacent unoccupied enemy territory")
	if not claim.accepted:
		quit(1)
		return
	expect(battle.get_state().ownership[1][3] == 0 and battle.get_state().scar_hp == 8, "Claim changes ownership without damaging Scar")
	expect(battle.command(&"move", {"cell": Vector2i(3, 1)}).accepted, "Claimed territory becomes traversable on the next round")
	var before_invalid: Dictionary = battle.get_state()
	expect(not battle.command(&"claim", {"cell": Vector2i(4, 1)}).accepted, "Scar's occupied tile cannot be claimed")
	expect(battle.get_state() == before_invalid, "An invalid claim consumes nothing")
	battle.reset()
	var reset_state: Dictionary = battle.get_state()
	var waited: Dictionary = battle.command(&"wait")
	expect(waited.accepted, "Waiting spends the action and lets Scar fire")
	if not waited.accepted:
		quit(1)
		return
	battle.command(&"move", {"cell": Vector2i(2, 1)})
	var barrage_escape: Dictionary = battle.command(&"shift", {"row": 1, "direction": 1})
	expect(barrage_escape.events[1].columns == [1, 2], "A barrage warning stays at both announced columns")
	expect(battle.get_state().arthur_cell == Vector2i(3, 1) and battle.get_state().arthur_hp == 4, "Moving then shifting escapes the wide barrage without attacking")
	battle.reset()
	battle.command(&"move", {"cell": Vector2i(2, 1)})
	battle.command(&"attack")
	var single_shift: Dictionary = battle.command(&"shift", {"row": 1, "direction": -1})
	expect(single_shift.accepted and battle.get_state().arthur_hp == 6 and battle.get_state().arthur_cell == Vector2i(1, 1), "One Shift alone escapes the first-encounter barrage without a preparatory step")
	battle.reset()
	for turn in range(3):
		battle.command(&"wait")
	expect(battle.get_state().outcome == &"defeat" and battle.get_state().arthur_hp == 0, "Three unavoided shots end the encounter")
	expect(not battle.command(&"attack").accepted, "No actions are accepted after defeat")
	battle.reset()
	expect(battle.get_state() == reset_state, "Retry restores the entire starting encounter, not only HP")
	var winning_route: Array = [
		[&"move", {"cell": Vector2i(0, 1)}], [&"attack", {}],
		[&"move", {"cell": Vector2i(1, 1)}], [&"shift", {"row": 1, "direction": 1}],
		[&"move", {"cell": Vector2i(3, 1)}], [&"attack", {}],
		[&"move", {"cell": Vector2i(2, 1)}], [&"shift", {"row": 1, "direction": -1}],
		[&"move", {"cell": Vector2i(0, 1)}], [&"attack", {}],
		[&"move", {"cell": Vector2i(1, 1)}], [&"shift", {"row": 1, "direction": 1}],
		[&"attack", {}],
	]
	for step in winning_route:
		expect(battle.command(step[0], step[1]).accepted, "The documented tactical route accepts each action")
	expect(battle.get_state().outcome == &"victory" and battle.get_state().scar_hp == 0, "Four ranged hits defeat Scar")
	expect(battle.get_state().arthur_hp == 6, "A lethal shot cancels Scar's pending retaliation")
	expect(not battle.command(&"shift", {"row": 1, "direction": 1}).accepted, "Victory also stops commands")
	battle.reset()
	for invalid in [[&"move", {"cell": Vector2i(2, 2)}], [&"move", {"cell": Vector2i(-1, 1)}], [&"move", {"cell": "wrong type"}], [&"shift", {"row": 3, "direction": 1}], [&"shift", {"row": 0, "direction": 0}], [&"shift", {"row": "0", "direction": 1}], [&"unknown", {}]]:
		expect(not battle.command(invalid[0], invalid[1]).accepted, "Malformed or illegal actions are rejected")
		expect(battle.get_state() == reset_state, "Rejected actions leave all state untouched")
	battle.command(&"move", {"cell": Vector2i(1, 0)})
	var after_step: Dictionary = battle.get_state()
	expect(not battle.command(&"move", {"cell": Vector2i(2, 0)}).accepted, "Only one step is available per round")
	expect(not battle.command(&"attack").accepted and battle.get_state() == after_step, "An out-of-row shot does not consume the action")
	var snapshot: Dictionary = battle.get_state()
	snapshot.ownership[0][0] = 99
	expect(battle.get_state().ownership[0][0] == 0, "Callers cannot mutate battle state through snapshots")
	if not failed:
		print("PASS: Approved battle-command behaviors.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
