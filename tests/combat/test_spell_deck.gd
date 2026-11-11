extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	root.add_child(arena)
	await process_frame
	arena.start()
	var state: Dictionary = arena.get_state()
	expect(state.has("deck"), "The real encounter exposes its two-slot deck and mana")
	if not state.has("deck"):
		arena.queue_free()
		await process_frame
		quit(1)
		return
	expect(state.deck.hand.size() == 2 and state.deck.remaining == 6 and state.deck.mana == 8.0,
		"A fresh encounter loads two cards from its complete six-card kit at full mana")
	var previous_left: Dictionary = state.deck.hand[0]
	var cost: float = state.deck.hand[1].cost
	Input.action_press(&"cast_right")
	await frames(2)
	Input.action_release(&"cast_right")
	state = arena.get_state()
	expect(state.deck.casts == 1 and state.deck.remaining == 5, "A successful physical action consumes one loaded spell")
	expect(state.deck.hand[1].id == previous_left.id, "Using the right slot moves the old left spell right")
	expect(state.deck.mana >= 8.0 - cost and state.deck.mana < 8.0 - cost + 0.1,
		"Casting pays the card's mana cost, then regenerates over engine time")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	arena.loadout = arena.loadout.duplicate()
	arena.loadout.max_mana = 2.0
	arena.loadout.shuffle_freeze_seconds = 0.0
	arena.loadout.mana_per_second = 0.0
	var card = load("res://resources/combat/spells/bark_guard.tres")
	arena.loadout.cards.assign([card, card])
	root.add_child(arena)
	await process_frame
	arena.start()
	await tap(&"cast_left")
	expect(arena.get_state().deck.hand.size() == 2 and arena.get_state().deck.hand[0].is_empty(),
		"Without a new draw, casting Q leaves its slot empty rather than changing the right card's key")
	await tap(&"cast_right")
	state = arena.get_state()
	expect(state.deck.has("shuffle_remaining"), "Exhausting the real hand starts a timed reload")
	if state.deck.has("shuffle_remaining"):
		expect(state.deck.hand.is_empty() and state.deck.shuffle_remaining > 2.4,
			"Automatic reload removes the hand for the base 2.5 second shuffle")
		await frames(155)
		state = arena.get_state()
		expect(state.deck.hand.size() == 2 and state.deck.mana == 0,
			"Shuffling reloads cards but does not grant free mana")
		var before: Dictionary = state.deck
		await tap(&"cast_left")
		expect(arena.get_state().deck == before, "An unaffordable cast consumes neither a card nor mana")
		await tap(&"combat_shuffle")
		expect(arena.get_state().deck.shuffle_remaining > 2.55,
			"Manual shuffle discards the remaining hand and increases the next duration")
	arena.queue_free()
	await process_frame
	if not failed:
		print("PASS: Real two-slot spell hand, draw and mana spending.")
	quit(1 if failed else 0)

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame

func tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
