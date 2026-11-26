extends SceneTree

# Capture real production scenes at 10 FPS; no altered art or simulated shader GIF.
func _initialize() -> void:
	record.call_deferred()

func record() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		push_error("Run with rendering and pass an output folder after --.")
		quit(1)
		return
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	for page in range(80):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
	demo.get_node("Exploration/Arthur").position = Vector2(160, 710)
	demo.get_node("Exploration/Arthur/Camera").reset_smoothing()
	for frame in range(480):
		if frame == 240:
			demo.get_node("Exploration/Arthur").position = Vector2(1140, 710)
			assert(demo.interact())
			demo.get_node("Exploration/Arthur").position = Vector2(900, 710)
			demo.get_node("Exploration/Arthur/Camera").reset_smoothing()
		await physics_frame
		if frame % 6 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder.path_join("frame-%04d.png" % (frame / 6)))
	demo.queue_free()
	await process_frame
	print("Saved 80 real-game foliage frames (eight seconds at 10 FPS).")
	quit()
