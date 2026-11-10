extends SceneTree

var failed := false

func _initialize() -> void:
	var arthur := load("res://assets/character_animations/arthur/arthur_sprite_frames.tres") as SpriteFrames
	expect(arthur != null, "Arthur animation resource loads")
	if arthur != null:
		expect(arthur.has_animation(&"ranged"), "Arthur can play the supplied ranged attack")
		if arthur.has_animation(&"ranged"):
			expect(arthur.get_frame_count(&"ranged") == 12, "Arthur ranged attack retains all 12 supplied frames")
			expect(not arthur.get_animation_loop(&"ranged"), "Arthur ranged attack completes instead of looping")
	var scar_path := "res://assets/character_animations/scar/scar_sprite_frames.tres"
	expect(ResourceLoader.exists(scar_path), "Scar's supplied actions can be loaded")
	if ResourceLoader.exists(scar_path):
		var scar := load(scar_path) as SpriteFrames
		for animation in {&"idle": 2, &"prep": 14, &"shoot": 5, &"walk": 14}:
			expect(scar.has_animation(animation), "Scar can play " + String(animation))
			if scar.has_animation(animation):
				expect(scar.get_frame_count(animation) == {&"idle": 2, &"prep": 14, &"shoot": 5, &"walk": 14}[animation], "Scar retains supplied " + String(animation) + " frames")
			expect(not scar.get_animation_loop(&"shoot"), "Scar's shot completes")
	_test_actor_playback.call_deferred()

func _test_actor_playback() -> void:
	for entry in [["res://scenes/characters/battle_arthur.tscn", &"ranged"], ["res://scenes/characters/scar.tscn", &"shoot"]]:
		var actor = load(entry[0]).instantiate()
		root.add_child(actor)
		expect(actor.has_signal(&"fired"), "Supplied attack playback exposes its firing cue for synchronized feedback")
		if not actor.has_signal(&"fired"):
			actor.queue_free()
			await process_frame
			quit(1)
			return
		var cues: Array[bool] = []
		actor.fired.connect(func(): cues.append(true))
		await actor.play_once(entry[1], 10.0)
		expect(cues.size() == 1, "Each supplied attack fires one cue before playback completes")
		actor.queue_free()
		await process_frame
	if not failed:
		print("PASS: Arthur ranged and Scar clips load, complete, and emit synchronized firing cues.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
