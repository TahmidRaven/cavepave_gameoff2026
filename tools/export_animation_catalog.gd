extends SceneTree

# Read-only catalogue export. Preview sheets go under builds/, never into source art.
var output := "res://builds/animation-catalog"
var clips: Array[Dictionary] = []

func _initialize() -> void:
	export_catalog.call_deferred()

func export_catalog() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output.path_join("generated"))
	for directory in ["res://assets", "res://resources"]:
		for path in resource_files(directory):
			if not FileAccess.get_file_as_string(path).begins_with("[gd_resource type=\"SpriteFrames\""):
				continue
			var frames := load(path) as SpriteFrames
			for animation in frames.get_animation_names():
				if frames.get_frame_count(animation) > 0:
					export_frames(path, frames, animation)
	if DisplayServer.get_name() != "headless":
		await export_procedural()
	var file := FileAccess.open(output.path_join("native_clips.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(clips, "\t"))
	print("Exported %d native animation/capture clips without changing source assets." % clips.size())
	quit()

func resource_files(directory: String) -> PackedStringArray:
	var result := PackedStringArray()
	for name in DirAccess.get_files_at(directory):
		if name.ends_with(".tres"):
			result.append(directory.path_join(name))
	for name in DirAccess.get_directories_at(directory):
		result.append_array(resource_files(directory.path_join(name)))
	return result

func export_frames(path: String, frames: SpriteFrames, animation: StringName) -> void:
	var images: Array[Image] = []
	var metadata: Array[Dictionary] = []
	for index in range(frames.get_frame_count(animation)):
		var texture := frames.get_frame_texture(animation, index)
		var image := texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		images.append(image)
		var source := texture.resource_path
		var region := Rect2()
		if texture is AtlasTexture:
			source = texture.atlas.resource_path
			region = texture.region
		metadata.append({"source": source.trim_prefix("res://"), "duration": frames.get_frame_duration(animation, index),
			"atlas_region": [region.position.x, region.position.y, region.size.x, region.size.y]})
	var id := (path + "::" + str(animation)).sha256_text().left(16)
	var record := sheet(id, images, metadata)
	record.merge({"resource": path, "animation": str(animation), "fps": frames.get_animation_speed(animation),
		"loop": frames.get_animation_loop(animation), "native": true})
	clips.append(record)

func sheet(id: String, images: Array[Image], metadata: Array[Dictionary] = []) -> Dictionary:
	var cell := Vector2i.ZERO
	for image in images:
		cell = cell.max(image.get_size())
	var columns := mini(8, images.size())
	var atlas := Image.create(cell.x * columns, cell.y * ceili(float(images.size()) / columns), false, Image.FORMAT_RGBA8)
	var frames: Array[Dictionary] = []
	for index in range(images.size()):
		var image := images[index]
		var at := Vector2i(index % columns, index / columns) * cell
		atlas.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), at)
		var frame := {"x": at.x, "y": at.y, "w": image.get_width(), "h": image.get_height(), "duration": 1.0}
		if index < metadata.size():
			frame.merge(metadata[index], true)
		frames.append(frame)
	var destination := "generated/" + id + ".png"
	assert(atlas.save_png(output.path_join(destination)) == OK)
	return {"id": id, "sheet": destination, "frames": frames, "width": cell.x, "height": cell.y}

func capture(viewport: SubViewport) -> Image:
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

func record_effect(id: String, title: String, images: Array[Image], fps: float, sources: Array, origin := "code", note := "") -> void:
	var record := sheet(id, images)
	record.merge({"title": title, "fps": fps, "loop": false, "native": false, "origin": origin,
		"sources": sources, "note": note, "group": "Code effects", "status": "in-use", "kind": "animation"})
	clips.append(record)

func export_procedural() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(512, 320)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Node2D.new()
	viewport.add_child(stage)
	var board = load("res://scripts/combat/arena_board.gd").new()
	board.name = "Board"
	board.layout = ArenaLayout.new()
	board.position = Vector2(16, 90)
	board.size = Vector2(480, 176)
	stage.add_child(board)
	board.hide()
	var fields := CombatFields.new()
	fields.name = "Fields"
	stage.add_child(fields)
	var spatial = load("res://scripts/combat/spatial_effects.gd").new()
	stage.add_child(spatial)
	# Sword/dagger/mantis are exported from the artist SpriteFrames above;
	# the old procedural slash is no longer a production effect or preview.
	for setup in [["starfall", "blast"], ["thorn_sigil", "trap"], ["bark_guard", "guard"], ["mend", "heal"]]:
		var path: String = "res://resources/combat/spells/" + setup[0] + ".tres"
		var card: SpellCard = load(path)
		var kind := StringName(setup[1])
		var cells: Array[Vector2i] = card.target_cells(Vector2i(1, 2), 1, board.layout)
		if kind in [&"heal", &"guard"]:
			cells.assign([Vector2i(4, 2)])
		fields.clear()
		fields.place(kind, cells, 0, 0, card.windup_seconds if kind in [&"trap", &"blast"] else 0.0,
			card.duration_seconds, card.color, Vector2i(1, 2), 1, card.root_seconds)
		var count := 42 if kind == &"trap" else (28 if kind == &"blast" else 12)
		var fps := 20.0 if kind in [&"trap", &"blast"] else 30.0
		var images: Array[Image] = []
		for index in range(count):
			spatial.queue_redraw()
			images.append(await capture(viewport))
			var occupants: Array[Dictionary] = []
			if kind == &"trap" and index >= 30:
				occupants.append({"cell": cells[0], "team": 1})
			fields.advance(1.0 / fps, occupants)
		record_effect("code-" + setup[0], card.display_name + " VFX", images, fps,
			[path, "res://scripts/combat/spatial_effects.gd", "res://scripts/combat/combat_fields.gd"], "code",
			"Actual Godot code rendering, isolated at catalogue board scale. Not artist-drawn sprite frames. Trap preview demonstrates an intentional trigger.")
	for kind in [&"blast"]:
		fields.clear()
		var cells: Array[Vector2i] = [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
		fields.place(kind, cells, 1, 0, 0.0, 0.3, Color("ff8a76"), Vector2i(4, 2), -1)
		var enemy_frames: Array[Image] = []
		for index in range(12):
			spatial.queue_redraw()
			enemy_frames.append(await capture(viewport))
			fields.advance(1.0 / 30.0, [])
		record_effect("code-enemy-" + str(kind), "Enemy scythe sweep" if kind == &"slash" else "Enemy ground eruption", enemy_frames, 30,
			["res://scripts/combat/spatial_effects.gd", "res://scripts/combat/arena.gd"], "code",
			"Actual enemy-colored variant of the shared spatial renderer. The encounter sequence owns the attack warning, timing and target cells.")
	fields.clear()
	spatial.hide()
	board.show()
	board.warning_cells.assign([Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)])
	var warnings: Array[Image] = []
	for index in range(24):
		board.warning_progress = index / 23.0
		board.queue_redraw()
		warnings.append(await capture(viewport))
	record_effect("code-warning", "Enemy tile warning", warnings, 24, ["res://scripts/combat/arena_board.gd"], "code", "Actual board renderer. Enemy-sequence timing controls this in-game; it is not a sprite sheet.")
	board.hide()
	var projectile := CombatProjectile.new()
	stage.add_child(projectile)
	var shots: Array[Image] = []
	for index in range(24):
		projectile.position = Vector2(60 + index * 16, 160)
		shots.append(await capture(viewport))
	record_effect("code-projectile", "Weapon / bolt projectile", shots, 30, ["res://scripts/combat/combat_projectile.gd"], "code", "Actual procedural projectile shape. Movement is shown for inspection; gameplay collision is owned by CombatProjectile.advance.")
	projectile.free()
	var fighter := CombatFighter.new()
	fighter.stats = FighterStats.new()
	fighter.hp = 100
	fighter.position = Vector2(256, 230)
	var fighter_view = load("res://scenes/characters/battle_arthur.tscn").instantiate()
	fighter_view.name = "View"
	fighter.add_child(fighter_view)
	stage.add_child(fighter)
	fighter_view.get_node("Sprite").sprite_frames = load("res://resources/cavepave/frames/arthur.tres")
	fighter_view.get_node("Sprite").pause()
	fighter_view.hide()
	for flag in ["shielded", "rooted"]:
		fighter.set(flag, true)
		var overlay: Array[Image] = [await capture(viewport)]
		record_effect("code-" + flag, "Shield status overlay" if flag == "shielded" else "Root status overlay", overlay, 0,
			["res://scripts/combat/combat_fighter.gd"], "code", "Static procedural status overlay around a fighter, not an animated artist sprite or a separately drawn character.")
		clips.back()["kind"] = "pose"
		fighter.set(flag, false)
	fighter_view.show()
	fighter.take_hit(1)
	var hit_flash: Array[Image] = []
	for index in range(20):
		hit_flash.append(await capture(viewport))
	record_effect("code-hit-flash", "Fighter hit flash", hit_flash, 60,
		["res://scripts/combat/combat_fighter.gd", "res://resources/cavepave/frames/arthur.tres"], "hybrid",
		"Actual CombatFighter.take_hit tint tween over an artist frame. This is separate from the unused single-frame Arthur hurt pose.")
	fighter.free()
	stage.free()
	viewport.size = Vector2i(440, 620)
	var tree := Sprite2D.new()
	tree.centered = false
	tree.position = Vector2(20, 10)
	tree.scale = Vector2(2, 2)
	tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree.texture = load("res://assets/cavepave/tiles_and_props/props/forest_assets/tree_1.png")
	tree.material = load("res://resources/cavepave/materials/canopy_wind.tres").duplicate()
	viewport.add_child(tree)
	var wind: Array[Image] = []
	for index in range(40):
		tree.material.set_shader_parameter("animation_time", index * 0.1)
		wind.append(await capture(viewport))
	record_effect("code-canopy", "Canopy wind and dappled light", wind, 10,
		["res://shaders/foliage/canopy_wind.gdshader", "res://scripts/environments/canopy_wind.gd", tree.texture.resource_path], "hybrid",
		"Artist tree illustration plus shader-driven motion. The trunk is pinned; there are no newly painted tree frames.")
	tree.free()
	var fade_room := ExplorationRoom.new()
	viewport.add_child(fade_room)
	var anchor := Node2D.new()
	anchor.name = "Canopy"
	anchor.position = Vector2(220, 600)
	fade_room.add_child(anchor)
	var fading_tree := Sprite2D.new()
	fading_tree.name = "Sprite"
	fading_tree.centered = false
	fading_tree.position = Vector2(-200, -482)
	fading_tree.scale = Vector2(2, 2)
	fading_tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fading_tree.texture = load("res://assets/cavepave/tiles_and_props/props/forest_assets/tree_1.png")
	anchor.add_child(fading_tree)
	fade_room.canopy_paths.assign([^"Canopy/Sprite"])
	var fades: Array[Image] = []
	for index in range(28):
		fade_room.update_occlusion(Vector2(220, 250) if index < 12 else Vector2(0, 600), 0.05)
		fades.append(await capture(viewport))
	record_effect("code-canopy-fade", "Foreground canopy visibility fade", fades, 20,
		["res://scripts/environments/exploration_room.gd", fading_tree.texture.resource_path], "hybrid",
		"Actual player-occlusion fade on artist scenery. Alpha moves toward 38 percent behind a canopy and returns to full opacity when clear.")
	fade_room.free()
	viewport.size = Vector2i(512, 320)
	var leaves = load("res://scripts/environments/ambient_particles.gd").new()
	leaves.region = Rect2(0, 0, 512, 320)
	leaves.amount = 12
	leaves.particle_scale = 2.0
	leaves.textures.assign([load("res://assets/cavepave/tiles_and_props/leaf_effects/leaf_one.png"), load("res://assets/cavepave/tiles_and_props/leaf_effects/leaf_two.png")])
	leaves.shadow_textures.assign([load("res://assets/cavepave/tiles_and_props/leaf_effects/leaf_one_shadow.png"), load("res://assets/cavepave/tiles_and_props/leaf_effects/leaf_two_shadow.png")])
	leaves.material = load("res://resources/cavepave/materials/falling_leaf.tres")
	viewport.add_child(leaves)
	leaves.set_process(false)
	var flutter: Array[Image] = []
	for index in range(40):
		leaves.call("_process", 0.1)
		flutter.append(await capture(viewport))
	record_effect("code-leaves", "Falling leaves, flutter and shadows", flutter, 10,
		["res://scripts/environments/ambient_particles.gd", "res://shaders/foliage/falling_leaf.gdshader", "res://assets/cavepave/tiles_and_props/leaf_effects/"], "hybrid",
		"Artist leaf/shadow textures plus coded drift, tumble and lighting. Isolated 12-leaf sample; production outdoor rooms use 46 each.")
	leaves.free()
	var motes = load("res://scripts/environments/ambient_particles.gd").new()
	motes.region = Rect2(0, 0, 512, 320)
	motes.amount = 44
	motes.velocity = Vector2(5, -12)
	motes.tint = Color(1, 0.8, 0.45, 0.4)
	viewport.add_child(motes)
	motes.set_process(false)
	var dust: Array[Image] = []
	for index in range(32):
		motes.call("_process", 0.1)
		dust.append(await capture(viewport))
	record_effect("code-motes", "Cave / title dust motes", dust, 10,
		["res://scripts/environments/ambient_particles.gd"], "code", "Procedurally drawn dots; no artist sprite frames. Cave/title use different colors and density presets of this component.")
	motes.free()
	var lumen = load("res://scripts/environments/ambient_motion.gd").new()
	lumen.position = Vector2(256, 180)
	viewport.add_child(lumen)
	lumen.set_process(false)
	var fly := AnimatedSprite2D.new()
	fly.sprite_frames = load("res://resources/cavepave/frames/lumen.tres")
	fly.animation = &"idle"
	fly.position = Vector2(-65, -60)
	fly.centered = false
	lumen.add_child(fly)
	fly.pause()
	var bob: Array[Image] = []
	for index in range(40):
		lumen.call("_process", 0.1)
		fly.frame = floori(index * 0.9) % fly.sprite_frames.get_frame_count(&"idle")
		bob.append(await capture(viewport))
	record_effect("code-lumen-bob", "Lumen floating motion", bob, 10,
		["res://scripts/environments/ambient_motion.gd", "res://resources/cavepave/frames/lumen.tres"], "hybrid",
		"Artist flying frames plus the actual coded floating path. The path does not add new wing-animation artwork.")
	lumen.free()
	var arthur = load("res://scenes/characters/arthur.tscn").instantiate()
	arthur.position = Vector2(256, 250)
	arthur.scale = Vector2(1.5, 1.5)
	viewport.add_child(arthur)
	arthur.set_physics_process(false)
	arthur.start_jump()
	var jump: Array[Image] = []
	for index in range(30):
		arthur.update_jump(1.0 / 40.0)
		arthur.update_state(false)
		arthur.update_visuals()
		jump.append(await capture(viewport))
	record_effect("code-hop", "Arthur top-down hop", jump, 40,
		["res://scripts/characters/arthur_controller.gd", "res://assets/character_animations/arthur/frames/pixil-frame-16.png"], "hybrid",
		"A single artist jump pose moved by the controller, with a shrinking ground shadow. Not a hand-drawn multi-frame jump cycle.")
	arthur.free()
	viewport.free()
