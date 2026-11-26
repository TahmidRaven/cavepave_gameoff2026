extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await frames(10)
	var village: ExplorationRoom = demo.get_node("Exploration/Village")
	var forest: ExplorationRoom = demo.get_node("Exploration/Forest")
	var tree: Sprite2D = village.get_node("ForegroundTree/Sprite")
	var leaves: Node2D = village.get_node("Leaves")
	var hidden_tree: Sprite2D = forest.get_node("NorthTree/Sprite")
	expect(tree.material is ShaderMaterial and leaves.material is ShaderMaterial, "Native village trees and falling leaves have GPU materials")
	expect(tree.material != hidden_tree.material, "Each tree owns an independent material clock")
	expect(clock(tree) > 0 and clock(hidden_tree) == 0, "Only active-room shader clocks advance")
	expect(leaves.shadow_textures.size() == 2 and leaves.textures.size() == 2, "Both artist leaf/shadow pairs are preserved")
	expect(demo.get_node("Exploration/Cave/CaveMotes").material == null, "Leaf materials do not recolor cave particles")
	var tree_time := clock(tree)
	var leaf_time := clock(leaves)
	demo.set_menu_suspended(true)
	await frames(20)
	expect(clock(tree) == tree_time and clock(leaves) == leaf_time, "The menu freezes GPU wind and falling-leaf lighting exactly")
	demo.set_menu_suspended(false)
	await frames(8)
	expect(clock(tree) > tree_time and clock(leaves) > leaf_time, "Wind resumes without resetting or skipping shader time")
	finish_dialogue(demo)
	demo.get_node("Exploration/Arthur").position = Vector2(1140, 710)
	expect(demo.interact(), "Native village exit reaches the grove")
	tree_time = clock(tree)
	await frames(10)
	expect(clock(tree) == tree_time and clock(hidden_tree) > 0, "Room transitions freeze hidden canopies and start visible ones")
	demo.get_node("Exploration/Arthur").position = Vector2(970, 702)
	expect(demo.interact(), "Scar remains interactable with foliage effects enabled")
	finish_dialogue(demo)
	var battle = demo.get_node("UI/Battle")
	var backdrop: ExplorationRoom
	for child in battle.get_children():
		if child is ExplorationRoom:
			backdrop = child
	expect(backdrop != null and demo.get_demo_state().mode == &"battle", "Battle creates the forest biome")
	var battle_tree: Sprite2D = backdrop.get_node("NorthTree/Sprite")
	await frames(10)
	expect(clock(battle_tree) > 0, "Battle foliage animates during a live encounter")
	var battle_time := clock(battle_tree)
	var world_time := clock(hidden_tree)
	battle.set_paused(true)
	await frames(16)
	expect(clock(battle_tree) == battle_time and clock(hidden_tree) == world_time, "Combat pause freezes the backdrop; covered exploration is idle")
	battle.set_paused(false)
	await frames(8)
	expect(clock(battle_tree) > battle_time, "Combat resume restores its foliage clock")
	expect(demo.return_from_battle(), "The encounter still returns normally")
	battle_time = clock(battle_tree)
	await frames(10)
	expect(clock(battle_tree) == battle_time, "Hidden battle scenery stops rendering animation updates")
	demo.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await check_rendered_canopy()
	if not failed:
		print("PASS: Foliage materials, independent clocks, menu/room/combat pause-resume and leaf/shadow isolation; rendered mode additionally checks canopy movement, fixed trunks and alpha.")
	quit(1 if failed else 0)

func check_rendered_canopy() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(440, 620)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var sprite := Sprite2D.new()
	sprite.texture = preload("res://assets/cavepave/tiles_and_props/props/forest_assets/tree_1.png")
	sprite.centered = false
	sprite.position = Vector2(20, 10)
	sprite.scale = Vector2(2, 2)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.material = preload("res://resources/cavepave/materials/canopy_wind.tres").duplicate()
	sprite.material.set_shader_parameter("animation_time", 0.0)
	viewport.add_child(sprite)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	sprite.material.set_shader_parameter("animation_time", 2.0)
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	expect(before.get_region(Rect2i(0, 0, 440, 310)).get_data() != after.get_region(Rect2i(0, 0, 440, 310)).get_data(), "GPU rendering changes canopy pixels over time")
	expect(before.get_region(Rect2i(0, 340, 440, 240)).get_data() == after.get_region(Rect2i(0, 340, 440, 240)).get_data(), "GPU rendering keeps trunk/root pixels exactly still")
	sprite.modulate.a = 0.38
	await RenderingServer.frame_post_draw
	var faded := viewport.get_texture().get_image()
	var maximum_alpha := 0.0
	for y in range(340, 490):
		for x in range(150, 280):
			maximum_alpha = maxf(maximum_alpha, faded.get_pixel(x, y).a)
	expect(maximum_alpha > 0.36 and maximum_alpha < 0.4, "Shader preserves the canopy-occlusion fade instead of overriding alpha")
	if not OS.get_cmdline_user_args().is_empty():
		var folder := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
		before.save_png(folder.path_join("canopy-before.png"))
		after.save_png(folder.path_join("canopy-wind.png"))
	viewport.queue_free()
	await process_frame

func clock(item: CanvasItem) -> float:
	return float(item.material.get_shader_parameter("animation_time"))

func finish_dialogue(demo: Node) -> void:
	for index in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()

func frames(count: int) -> void:
	for index in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
