extends SceneTree

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.theme = load("res://assets/ui/demo_theme.tres")
	var battle = load("res://scenes/combat/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	expect(visible_labels(battle).size() <= 5, "The idle fight shows only title, round, two HP labels, and one instruction")
	if not battle.has_method(&"get_available_actions"):
		push_error("FAIL: The first encounter exposes only its beginner actions")
		battle.queue_free()
		await process_frame
		quit(1)
		return
	expect(battle.get_available_actions() == [&"attack", &"shift", &"wait"], "The first encounter offers Attack, Shift, and Wait, not Claim")
	await battle.perform(&"move", {"cell": Vector2i(2, 1)})
	var before_claim: Dictionary = battle.get_state()
	expect(not (await battle.perform(&"claim", {"cell": Vector2i(3, 1)})).accepted and battle.get_state() == before_claim, "Hidden Claim cannot be triggered through this encounter's command interface")
	battle.start_battle()
	var fresh: Dictionary = battle.get_state()
	send_key(KEY_1)
	await process_frame
	expect(battle.get_state() == fresh, "Choosing Attack previews the consequence instead of immediately spending the action")
	if failed:
		await create_timer(2.0).timeout
		battle.queue_free()
		await process_frame
		quit(1)
		return
	var danger: Dictionary = battle.get_action_preview()
	expect(danger.action == &"attack" and danger.predicted_damage == 2 and danger.label == "Arthur will take 2 damage.", "The confirmation preview explicitly warns about retaliation")
	expect(visible_labels(battle).count("Arthur will take 2 damage.") == 1, "The consequence appears once, beside confirmation, not in two panels")
	send_key(KEY_1)
	await process_frame
	expect(battle.get_state() == fresh, "Repeated action selection still cannot confirm or deal damage")
	send_key(KEY_2)
	await process_frame
	var shift_directions := 0
	for button in battle.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and (button.text.contains("Left") or button.text.contains("Right")):
			shift_directions += 1
	expect(shift_directions == 2, "Shift starts with just two direction buttons for Arthur's row, not six row/direction choices")
	expect(battle.get_action_preview().is_empty() and battle.get_state() == fresh, "Switching from Attack to Shift clears the old confirmation until a row is chosen")
	if failed:
		battle.queue_free()
		await process_frame
		quit(1)
		return
	send_key(KEY_ENTER)
	await process_frame
	expect(battle.get_state() == fresh, "Enter cannot execute the previous attack while Shift is awaiting a row")
	send_key(KEY_1)
	await process_frame
	await capture("feedback-danger")
	send_key(KEY_ESCAPE)
	await process_frame
	expect(battle.get_action_preview().is_empty() and battle.get_state() == fresh, "Cancelling the preview spends nothing")
	await battle.perform(&"move", {"cell": Vector2i(0, 1)})
	send_key(KEY_1)
	await process_frame
	expect(battle.get_action_preview().label == "Safe" and battle.get_action_preview().predicted_damage == 0, "Stepping out of the warning changes the preview to Safe")
	await capture("feedback-safe")
	send_key(KEY_ENTER)
	send_key(KEY_ENTER)
	await battle.action_finished
	expect(battle.get_state().scar_hp == 6 and battle.get_state().arthur_hp == 6 and battle.get_state().round == 2, "Only confirmation commits the previewed action and advances the round")
	if DisplayServer.get_name() != "headless":
		var before_shift: Dictionary = battle.get_state()
		send_key(KEY_2)
		await process_frame
		click_button(battle, "Right  >")
		await process_frame
		expect(battle.get_action_preview().arguments == {"row": 1, "direction": 1} and battle.get_action_preview().predicted_damage == 2, "Shifting into the barrage shows a damage warning before confirmation")
		await capture("feedback-unsafe-shift")
		click_button(battle, "<  Left")
		await process_frame
		expect(battle.get_state() == before_shift and battle.get_action_preview().label == "Safe", "Changing the Shift preview updates safety without moving actors")
		await create_timer(1.0).timeout
		expect(battle.get_state() == before_shift, "The looping row-slide demonstration cannot spend a turn or move live battle cells")
		await capture("feedback-safe-shift")
		send_key(KEY_ENTER)
		await battle.action_finished
		expect(battle.get_state().arthur_cell == Vector2i(5, 1) and battle.get_state().arthur_hp == 6, "Confirming one safe Shift escapes the barrage with no preparatory step")
		var before_wait: Dictionary = battle.get_state()
		send_key(KEY_3)
		await process_frame
		expect(battle.get_state() == before_wait and battle.get_action_preview().action == &"wait" and battle.get_action_preview().predicted_damage == 2, "Wait also requires a consequence preview and confirmation")
		send_key(KEY_ESCAPE)
		send_key(KEY_2)
		await process_frame
		click_at(Vector2(100, 280))
		await process_frame
		click_button(battle, "<  Left")
		await process_frame
		expect(battle.get_action_preview().arguments == {"row": 0, "direction": -1}, "Another row can still be selected directly on the board")
		click_at(Vector2(100, 510))
		await process_frame
		expect(battle.get_action_preview().is_empty(), "Choosing another row clears its predecessor's consequence and confirmation")
		click_button(battle, "Right  >")
		await process_frame
		expect(battle.get_action_preview().arguments == {"row": 2, "direction": 1}, "All three rows remain shiftable without six permanent direction buttons")
		send_key(KEY_ESCAPE)
		await process_frame
		expect(battle.get_state() == before_wait, "Cancelling an animated preview restores presentation without changing the encounter")
	battle.start_battle()
	await battle.perform(&"move", {"cell": Vector2i(1, 0)})
	var before_invalid: Dictionary = battle.get_state()
	send_key(KEY_1)
	await process_frame
	expect(not battle.get_action_preview().accepted and battle.get_action_preview().label != "Safe", "An out-of-row attack is invalid rather than falsely safe")
	send_key(KEY_ENTER)
	await process_frame
	expect(battle.get_state() == before_invalid, "Invalid previews cannot be confirmed")
	battle.queue_free()
	await process_frame
	if not failed:
		print("PASS: Beginner actions, consequence labels, cancel/confirm, and invalid-action safety.")
	quit(1 if failed else 0)

func send_key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func visible_labels(battle) -> Array[String]:
	var texts: Array[String] = []
	for label in battle.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and not label.text.is_empty():
			texts.append(label.text)
	return texts

func click_at(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func click_button(battle, text: String) -> void:
	for button in battle.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text == text:
			click_at(button.get_global_rect().get_center())
			return
	expect(false, "Visible button exists: " + text)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
