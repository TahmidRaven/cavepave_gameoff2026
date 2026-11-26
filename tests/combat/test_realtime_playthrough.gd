extends SceneTree

const DIRECTIONS := {&"combat_left": Vector2i.LEFT, &"combat_right": Vector2i.RIGHT,
	&"combat_up": Vector2i.UP, &"combat_down": Vector2i.DOWN}
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var weapon_only := OS.get_cmdline_user_args().has("--weapon-only")
	var spells_only := OS.get_cmdline_user_args().has("--spells-only")
	var battle = load("res://scenes/combat/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	battle.start_battle()
	await capture("01-spell-hand")
	var elapsed := 0.0
	var seen: Dictionary = {}
	for frame in range(9000):
		var state: Dictionary = battle.get_state()
		# Captures/desktop automation can steal focus. Only this unattended driver
		# explicitly chooses Resume; the separate flow suite verifies real suspension.
		if state.suspended:
			release_inputs()
			battle.set_paused(false)
			await physics_frame
			continue
		if not state.outcome.is_empty():
			break
		var kind: StringName = state.warning.kind
		if not kind.is_empty() and not seen.has(kind):
			seen[kind] = true
			await capture("02-" + kind)
		Input.action_release(&"combat_fire")
		# The default preview demonstrates deliberate spells, not a held gun.
		if weapon_only or (not spells_only and state.deck.shuffle_remaining > 0 and state.arthur.y == state.scar.y and frame % 45 < 2):
			Input.action_press(&"combat_fire")
		for action in DIRECTIONS:
			Input.action_release(action)
		var best: StringName = &""
		var score := cell_score(state.arthur, state)
		for action in DIRECTIONS:
			var cell: Vector2i = state.arthur + DIRECTIONS[action]
			var candidate := cell_score(cell, state) + 0.15
			if candidate < score:
				score = candidate
				best = action
		if not best.is_empty():
			Input.action_press(best)
		if frame % 12 == 3:
			Input.action_release(&"cast_left")
			Input.action_release(&"cast_right")
		if not weapon_only and frame % 12 == 0:
			for slot in range(state.deck.hand.size()):
				if not state.deck.hand[slot].is_empty() and state.deck.hand[slot].cost <= state.deck.mana and wants_cast(state.deck.hand[slot], state):
					Input.action_press(&"cast_left" if slot == 0 else &"cast_right")
					break
		await physics_frame
		elapsed += 1.0 / Engine.physics_ticks_per_second
	release_inputs()
	var result: Dictionary = battle.get_state()
	expect(result.outcome == &"victory", "The production encounter is winnable through movement, mana spells and the free weapon")
	if weapon_only:
		expect(result.deck.casts == 0 and result.deck.shuffles == 0, "The weapon-focused journey wins without casting or shuffling")
	else:
		expect(result.deck.casts >= 12 and result.deck.shuffles >= 2, "The complete journey exercises repeated deck cycles, not just weapon damage")
		for id in [&"gale_cleave", &"starfall", &"thorn_sigil"]:
			expect(result.deck.cast_counts.get(id, 0) > 0, "The production journey actually uses " + id)
		if spells_only:
			expect(result.weapon_shots == 0, "The spell-only journey wins without a single free weapon shot")
	expect(seen.size() == 5, "All five replacement spatial sequences occur in the production fight")
	print("Automated Scar fight (%s): %.2fs; HP %d; spells %d; shuffles %d; weapon shots %d" % ["weapon only" if weapon_only else ("spells only" if spells_only else "mixed kit"), elapsed, result.arthur_hp, result.deck.casts, result.deck.shuffles, result.weapon_shots])
	await capture("03-victory")
	expect(battle.retry_encounter(), "The result menu restarts the entire encounter")
	expect(battle.get_state().deck.casts == 0 and battle.get_state().spell_power == 0 and battle.get_state().shield == 0,
		"Retry clears the accumulating build as well as HP")
	await capture("04-retry")
	for frame in range(9000):
		if battle.get_state().suspended:
			battle.set_paused(false)
		if not battle.get_state().outcome.is_empty():
			break
		await physics_frame
	expect(battle.get_state().outcome == &"defeat", "Ignoring warnings with production stats eventually loses")
	await capture("05-defeat")
	battle.queue_free()
	await process_frame
	if not failed:
		print("PASS: Production reference combat victory, full reset, and defeat.")
	quit(1 if failed else 0)

func cell_score(cell: Vector2i, state: Dictionary) -> float:
	if cell.x < 0 or cell.x >= state.columns or cell.y < 0 or cell.y >= state.rows or cell == state.scar or state.broken.has(cell):
		return 100000.0
	if state.split_territories and cell.x >= state.columns / 2:
		return 100000.0
	for bomb: Dictionary in state.bombs:
		if bomb.cell == cell:
			return 100000.0
	var goal_x := clampi(state.scar.x - 4, 0, state.columns / 2 - 1)
	for card: Dictionary in state.deck.hand:
		if card.get("effect", -1) == SpellCard.Effect.SLASH:
			goal_x = state.columns / 2 - 1
	if OS.get_cmdline_user_args().has("--weapon-only"):
		goal_x = 1
	var score := absf(cell.x - goal_x) + absf(cell.y - state.scar.y) * 2.0
	if state.warning.cells.has(cell):
		score += 80.0 if state.warning.remaining < 0.4 else 10.0
	for shot: Dictionary in state.projectiles:
		if shot.team == 0:
			continue
		var offset: Vector2 = Vector2(cell) - shot.position
		var axis := Vector2(shot.direction)
		if absf(offset.cross(axis)) < 0.4 and offset.dot(axis) >= -0.3 and offset.dot(axis) < 3.0:
			score += 100.0
	return score

func wants_cast(card: Dictionary, state: Dictionary) -> bool:
	var offset: Vector2i = state.scar - state.arthur
	match card.effect:
		SpellCard.Effect.SLASH:
			return offset.x > 0 and offset.x <= card.forward_tiles and absi(offset.y) <= card.area_radius
		SpellCard.Effect.BLAST:
			return absi(offset.x - card.forward_tiles) + absi(offset.y) <= card.area_radius
		SpellCard.Effect.TRAP:
			return absi(offset.x - card.forward_tiles) + absi(offset.y) <= 1
		SpellCard.Effect.BOLT, SpellCard.Effect.BURST:
			return offset.y == 0
	return true

func release_inputs() -> void:
	for action in DIRECTIONS:
		Input.action_release(action)
	for action in [&"combat_fire", &"cast_left", &"cast_right"]:
		Input.action_release(action)

func capture(label: String) -> void:
	var arguments := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			arguments.append(argument)
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
