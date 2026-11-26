extends "res://tests/combat/test_realtime_playthrough.gd"

# Production defaults, scripted positioning, and one deliberate spell per second.
# The optional basic weapon is deliberately not held in this preview.
func _run() -> void:
	var battle = load("res://scenes/combat/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	battle.start_battle()
	for frame in range(1810):
		var state: Dictionary = battle.get_state()
		if state.suspended:
			release_inputs()
			battle.set_paused(false)
			await physics_frame
			continue
		if not state.outcome.is_empty():
			release_inputs()
			await physics_frame
			continue
		for action in DIRECTIONS:
			Input.action_release(action)
		var best: StringName = &""
		var score := cell_score(state.arthur, state)
		for action in DIRECTIONS:
			var candidate := cell_score(state.arthur + DIRECTIONS[action], state) + 0.15
			if candidate < score:
				score = candidate
				best = action
		if not best.is_empty():
			Input.action_press(best)
		if frame % 60 == 3:
			Input.action_release(&"cast_left")
			Input.action_release(&"cast_right")
		if frame % 60 == 0:
			for slot in range(state.deck.hand.size()):
				var card: Dictionary = state.deck.hand[slot]
				if not card.is_empty() and card.cost <= state.deck.mana and wants_cast(card, state):
					Input.action_press(&"cast_left" if slot == 0 else &"cast_right")
					break
		await physics_frame
	print("Preview: %d casts, %d weapon shots, Scar %d HP" % [battle.get_state().deck.casts,
		battle.get_state().weapon_shots, battle.get_state().scar_hp])
	release_inputs()
	quit()
