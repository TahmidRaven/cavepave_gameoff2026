extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var demo = load("res://scenes/connected_demo.tscn").instantiate()
	root.add_child(demo)
	var world: ContinuousWorld = demo.get_node("Exploration")
	expect(world._surface_materials.size() == 2, "The production TileSet assigns shoreline and puddle materials")
	expect(load("res://resources/cavepave/materials/puddle_surface.tres").shader != load("res://resources/cavepave/materials/shoreline_surface.tres").shader,
		"Puddles and shoreline use genuinely different shaders, not tinted copies of one animation")
	var second: ContinuousWorld = load("res://scenes/world/connected_world.tscn").instantiate()
	root.add_child(second)
	second.process_mode = Node.PROCESS_MODE_DISABLED
	expect(world._surface_materials[0] != second._surface_materials[0], "Separate world instances do not share mutable water clocks")
	await frames(10)
	var time := world._surface_time
	expect(time > 0 and second._surface_time == 0, "Only processing worlds advance water")
	for material in world._surface_materials:
		expect(is_equal_approx(material.get_shader_parameter("animation_time"), time), "Tile materials follow the world clock")
		if material.shader.resource_path.ends_with("puddle_surface.gdshader"):
			expect(material.get_shader_parameter("use_world_mask") and material.get_shader_parameter("puddle_mask") is Texture2D,
				"Puddle rims sample real neighbouring world tiles rather than outlining atlas seams")
	expect(float(load("res://resources/cavepave/materials/puddle_surface.tres").get_shader_parameter("animation_time")) == 0, "Playing a world never changes the source material clock")
	demo.set_menu_suspended(true)
	await frames(12)
	expect(world._surface_time == time, "Esc/menu suspension freezes shoreline and puddle ripples")
	demo.set_menu_suspended(false)
	await frames(4)
	expect(world._surface_time > time, "Water resumes without resetting its phase")
	world.process_mode = Node.PROCESS_MODE_DISABLED
	time = world._surface_time
	await frames(8)
	expect(world._surface_time == time, "Combat exploration suspension freezes water")
	demo.queue_free()
	second.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await rendered_masks()
	if not failed:
		print("PASS: Production water materials, independent clocks and menu/battle freeze; GPU mode checks animated water, player contact, unchanged sand/rock/alpha and native pixel edges.")
	quit(1 if failed else 0)

func rendered_masks() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(500, 250)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var sprite := Sprite2D.new()
	sprite.texture = preload("res://assets/tiles/terrain/TileSet.png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	viewport.add_child(sprite)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var baseline := viewport.get_texture().get_image()
	var source := sprite.texture.get_image()
	for kind in ["shoreline", "puddle"]:
		sprite.material = load("res://resources/cavepave/materials/" + kind + "_surface.tres").duplicate()
		sprite.material.set_shader_parameter("animation_time", 0.0)
		await RenderingServer.frame_post_draw
		var before := viewport.get_texture().get_image()
		sprite.material.set_shader_parameter("animation_time", 2.0)
		await RenderingServer.frame_post_draw
		var after := viewport.get_texture().get_image()
		var changed := 0
		var damaged_dry_pixels := 0
		var damaged_alpha := 0
		var treated_puddle_edges := 0
		for y in range(250):
			for x in range(500):
				var original := source.get_pixel(x, y)
				var purple := original.b > original.r * 1.3 and original.b > original.g * 1.3 and original.b > 20.0 / 255.0
				var blue := original.b > original.r * 1.15 and original.g > original.r * 1.05 and original.b > 0.16
				var wet := purple if kind == "puddle" else blue
				if before.get_pixel(x, y) != after.get_pixel(x, y):
					changed += 1
				if kind == "puddle" and wet and before.get_pixel(x, y) != baseline.get_pixel(x, y):
					for axis in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var neighbour: Vector2i = Vector2i(x, y) + axis
						if neighbour.x < 0 or neighbour.y < 0 or neighbour.x >= 500 or neighbour.y >= 250:
							continue
						var adjacent := source.get_pixelv(neighbour)
						if not (adjacent.b > adjacent.r * 1.3 and adjacent.b > adjacent.g * 1.3 and adjacent.b > 20.0 / 255.0):
							treated_puddle_edges += 1
							break
				if not wet and (before.get_pixel(x, y) != baseline.get_pixel(x, y) or after.get_pixel(x, y) != baseline.get_pixel(x, y)):
					damaged_dry_pixels += 1
				if after.get_pixel(x, y).a != baseline.get_pixel(x, y).a:
					damaged_alpha += 1
		expect(changed > 100, "GPU water highlights actually animate: " + kind)
		expect(damaged_dry_pixels == 0, "Dry sand/red rock stays byte-identical: " + kind)
		expect(damaged_alpha == 0, "Terrain alpha and boundaries stay unchanged: " + kind)
		if kind == "puddle":
			expect(treated_puddle_edges > 200, "The puddle shader specifically softens/tints its inner rim, not only the middle")
			sprite.material.set_shader_parameter("player_position", Vector2(20, 220))
			sprite.material.set_shader_parameter("player_contact", 1.0)
			await RenderingServer.frame_post_draw
			var contact := viewport.get_texture().get_image()
			var contact_pixels := 0
			var contact_dry := 0
			var contact_far := 0
			for y in range(250):
				for x in range(500):
					if contact.get_pixel(x, y) == after.get_pixel(x, y):
						continue
					contact_pixels += 1
					var original := source.get_pixel(x, y)
					if not (original.b > original.r * 1.3 and original.b > original.g * 1.3 and original.b > 20.0 / 255.0) or contact.get_pixel(x, y).a != after.get_pixel(x, y).a:
						contact_dry += 1
					if Vector2(x, y).distance_to(Vector2(20, 220)) > 52.0:
						contact_far += 1
			expect(contact_pixels > 50 and contact_dry == 0 and contact_far == 0, "GPU player-contact ripples change only nearby purple water, never dry ground/alpha")
			sprite.material.set_shader_parameter("player_contact", 0.0)
			await RenderingServer.frame_post_draw
			expect(viewport.get_texture().get_image().get_data() == after.get_data(), "Removing player contact restores the original surface shader exactly")
		if not OS.get_cmdline_user_args().is_empty():
			var folder := OS.get_cmdline_user_args()[0]
			DirAccess.make_dir_recursive_absolute(folder)
			before.save_png(folder.path_join(kind + "-before.png"))
			after.save_png(folder.path_join(kind + "-ripples.png"))
	viewport.queue_free()
	await process_frame

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
