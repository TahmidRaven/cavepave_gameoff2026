extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	demo.advance_dialogue()
	# Freeze typewriter, leaf motion and shader clocks for an exact pixel comparison.
	demo.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	var tree: Node2D = demo.get_node("Exploration/Village/ForegroundTree")
	var dialogue: Control = demo.get_node("UI/DialogueDock/DialogueBox")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var with_tree := root.get_texture().get_image()
		tree.hide()
		await RenderingServer.frame_post_draw
		var without_tree := root.get_texture().get_image()
		var dock := Rect2i(0, 720, 1280, 144)
		expect(with_tree.get_region(dock).get_data() == without_tree.get_region(dock).get_data(),
			"The foreground tree cannot change any pixels in the active dialogue dock, including its margins")
		if not OS.get_cmdline_user_args().is_empty():
			var folder := OS.get_cmdline_user_args()[0]
			DirAccess.make_dir_recursive_absolute(folder)
			with_tree.save_png(folder.path_join("dialogue-tree-occlusion.png"))
		tree.show()
	var backing := dialogue.get_node_or_null("DockBacking") as ColorRect
	expect(backing != null and backing.color.a == 1.0, "Dialogue owns an opaque backing, not translucent scenery")
	if backing != null:
		expect(backing.get_global_rect() == Rect2(0, 720, 1280, 144), "The backing covers only the bottom 144-pixel dock")
	demo.process_mode = Node.PROCESS_MODE_INHERIT
	for page in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	if backing != null:
		expect(not backing.is_visible_in_tree(), "Closing dialogue removes the backing from exploration")
	expect(demo.get_node("Exploration/Village/Leaves").amount == 46 and demo.get_node("Exploration/Forest/Leaves").amount == 46,
		"Both outdoor rooms use 46 falling leaves, rounded from a 20 percent increase over 38")
	demo.queue_free()
	await process_frame
	if not failed:
		print("PASS: Active dialogue occludes foreground trees across the full dock; exploration stays unobstructed; both leaf counts are 46.")
	quit(1 if failed else 0)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
