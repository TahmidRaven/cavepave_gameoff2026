extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var battle = load("res://scenes/combat/battle.tscn").instantiate()
	root.add_child(battle)
	var arena = battle.get_node("Arena")
	arena.patterns.clear()
	arena.loadout = arena.loadout.duplicate()
	arena.loadout.cards.assign([load("res://resources/combat/spells/gale_cleave.tres")])
	expect(battle.start_battle(&"haze"), "The updated artist encounter starts")
	await frames(3)
	var view = arena.get_node("Fighters/Arthur/View")
	var sprite: AnimatedSprite2D = view.get_node("Sprite")
	expect(view.sprite_frames.get_frame_count(&"taser") == 6 and view.firing_frame == 3, "All six taser frames use a valid firing cue")
	Input.action_press(&"combat_fire")
	await frames(2)
	Input.action_release(&"combat_fire")
	expect(sprite.animation == &"taser" and sprite.position == Vector2(-50, -94), "Basic fire selects the new taser clip with planted feet")
	expect(arena.get_state().weapon_shots == 1 and arena.get_node("Projectiles").get_child_count() == 1, "The taser animation does not delay or duplicate the weapon shot")
	await capture("arthur-taser")
	var effects = arena.get_node("Effects")
	# A real projectile collision must select the artist taze effect.
	var saw_taze := false
	for tick in range(40):
		await physics_frame
		for effect in effects.get_node("World").get_children():
			if effect is AnimatedSprite2D and effect.animation == &"taze":
				saw_taze = true
	expect(saw_taze, "An actual basic-weapon hit triggers the artist taze sequence")
	Input.action_press(&"cast_left")
	await frames(2)
	Input.action_release(&"cast_left")
	expect(has_clip(effects, &"sword"), "Casting Gale Cleave triggers the artist sword at field impact")
	await frames(6)
	await capture("arthur-sword")
	var slash_cells: Array[Vector2i] = [Vector2i(2, 2)]
	arena.get_node("Fields").place(&"slash", slash_cells, 1, 0, 0, 0.3, Color.WHITE, Vector2i(4, 2), -1)
	expect(has_clip(effects, &"dagger"), "Haze slash field uses the dagger effect")
	battle.start_battle(&"thrantis")
	arena.get_node("Fields").place(&"slash", slash_cells, 1, 0, 0, 0.3, Color.WHITE, Vector2i(4, 2), -1)
	expect(has_clip(effects, &"mantis"), "Thrantis slash field uses the mantis effect")
	var effect: AnimatedSprite2D = effects.get_node("World").get_child(0)
	var before := effect.frame
	arena.set_suspended(true)
	await frames(18)
	expect(effect.frame == before, "Pause freezes artist effect frames")
	arena.set_suspended(false)
	await frames(30)
	expect(effects.get_node("World").get_child_count() == 0, "Artist effects clean themselves up after completion")
	arena.loadout.cards.assign([load("res://resources/combat/spells/seed_bolt.tres")])
	battle.start_battle(&"scar")
	await frames(2)
	Input.action_press(&"cast_left")
	await frames(2)
	Input.action_release(&"cast_left")
	expect(sprite.animation == &"ranged" and has_clip(effects, &"gun_poof"), "Projectile spell uses the gun pose and artist muzzle poof, not the taser pose")
	await capture("spell-gun-poof")
	effects.max_active = 4
	for index in range(12):
		effects.artist(&"sword", Vector2(200, 200), 1, index % 2 == 0)
	expect(effects.get_node("World").get_child_count() + effects.get_node("Casting").get_child_count() == 4, "Both artist effect layers share the existing active cap")
	battle.retry_encounter()
	expect(effects.get_node("World").get_child_count() + effects.get_node("Casting").get_child_count() == 0, "Retry removes every artist effect")
	battle.queue_free()
	await process_frame
	if not failed:
		print("PASS: New taser frames/anchor, actual weapon and spell triggers, five artist effects, pause, completion, cap and Retry cleanup; unchanged shot timing.")
	quit(1 if failed else 0)

func has_clip(effects: Node, clip: StringName) -> bool:
	for layer in ["World", "Casting"]:
		for effect in effects.get_node(layer).get_children():
			if effect is AnimatedSprite2D and effect.animation == clip:
				return true
	return false

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var arena := root.get_child(root.get_child_count() - 1).get_node("Arena")
	var battle := arena.get_parent()
	var previous_mode := battle.process_mode
	battle.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var before := root.get_texture().get_image()
	if label == "arthur-sword":
		var spatial: Node2D = arena.get_node("SpatialEffects")
		spatial.hide()
		await RenderingServer.frame_post_draw
		expect(before.get_data() == root.get_texture().get_image().get_data(), "Artist sword replaces the procedural arc instead of being layered under it")
		spatial.show()
	var hidden: Array[CanvasItem] = []
	if label == "arthur-taser":
		hidden.append(arena.get_node("Fighters/Arthur/View/Sprite"))
	else:
		var clip: StringName = &"sword" if label == "arthur-sword" else &"gun_poof"
		for layer in ["World", "Casting"]:
			for effect in arena.get_node("Effects/" + layer).get_children():
				if effect is AnimatedSprite2D and effect.animation == clip:
					hidden.append(effect)
	for node in hidden:
		node.hide()
	await RenderingServer.frame_post_draw
	expect(before.get_data() != root.get_texture().get_image().get_data(), "Updated combat contributes rendered pixels: " + label)
	for node in hidden:
		node.show()
	battle.process_mode = previous_mode
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		before.save_png(folder.path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
