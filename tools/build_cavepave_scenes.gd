extends SceneTree

const ART := "res://assets/cavepave/"
const RES := "res://resources/cavepave/"
const WORLD := "res://scenes/world/"
var replace_existing := false

func _initialize() -> void:
	build.call_deferred()

func save_resource(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path) and not replace_existing:
		push_error("Preserving existing authored resource: " + path + ". Use --replace-generated intentionally.")
		quit(1)
		return
	assert(ResourceSaver.save(resource, path) == OK, path)

func attach(root_node: Node, parent: Node, node: Node, node_name: String) -> void:
	node.name = node_name
	parent.add_child(node)
	node.owner = root_node

func save_scene(root_node: Node, path: String) -> void:
	var scene := PackedScene.new()
	assert(scene.pack(root_node) == OK)
	save_resource(scene, path)
	root_node.free()

func clip(frames: SpriteFrames, name: StringName, folder: String, speed: float, loop: bool, start := -1, stop := 1000) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name, speed)
	frames.set_animation_loop(name, loop)
	var files := Array(DirAccess.get_files_at(ART + folder))
	files.sort_custom(func(a: String, b: String): return a.naturalnocasecmp_to(b) < 0)
	for file in files:
		if file.ends_with(".png"):
			var number: int = file.get_basename().get_slice("_", file.get_basename().get_slice_count("_") - 1).to_int()
			if number >= start and number < stop:
				frames.add_frame(name, load(ART + folder + "/" + file))

func make_frames(id: String, clips: Array) -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for data in clips:
		clip(frames, data[0], data[1], data[2], data[3], data[4] if data.size() > 4 else -1, data[5] if data.size() > 5 else 1000)
	if id == "arthur":
		frames.add_animation(&"jump")
		frames.set_animation_loop(&"jump", false)
		frames.add_frame(&"jump", preload("res://assets/character_animations/arthur/frames/pixil-frame-16.png"))
	save_resource(frames, RES + "frames/" + id + ".tres")

func make_tileset(id: String, folder: String, count: int, blocked: Array[int]) -> void:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(50, 50)
	tiles.add_physics_layer()
	tiles.set_physics_layer_collision_layer(0, 1)
	for index in range(count):
		var source := TileSetAtlasSource.new()
		source.texture = load(ART + folder + "/pixil_frame_%d.png" % index)
		source.texture_region_size = Vector2i(50, 50)
		source.create_tile(Vector2i.ZERO)
		tiles.add_source(source, index)
		if blocked.has(index):
			var data := source.get_tile_data(Vector2i.ZERO, 0)
			data.set_collision_polygons_count(0, 1)
			data.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-25, -25), Vector2(25, -25), Vector2(25, 25), Vector2(-25, 25)]))
	save_resource(tiles, RES + "tiles/" + id + ".tres")

func prop(root_node: Node2D, name: String, path: String, point: Vector2, size_scale := 2.0, solid := false) -> Node2D:
	var anchor := Node2D.new()
	anchor.position = point
	anchor.scale = Vector2.ONE * size_scale
	attach(root_node, root_node, anchor, name)
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + path)
	var used := sprite.texture.get_image().get_used_rect()
	sprite.centered = false
	sprite.position = -Vector2(used.position.x + used.size.x / 2.0, used.end.y)
	if path.get_file().begins_with("tree_"):
		sprite.set_script(load("res://scripts/environments/canopy_wind.gd"))
		sprite.material = load(RES + "materials/canopy_wind.tres")
	attach(root_node, anchor, sprite, "Sprite")
	if solid:
		blocker(root_node, anchor, "Footprint", Vector2(0, -10), Vector2(28, 22))
	return anchor

func blocker(root_node: Node, parent: Node, name: String, point: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = point
	attach(root_node, parent, body, name)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	attach(root_node, body, shape, "Collision")

func actor(root_node: Node2D, name: String, frames_id: String, point: Vector2, anchor := Vector2(50, 96), size_scale := 1.5) -> Node2D:
	var holder := Node2D.new()
	holder.position = point
	holder.scale = Vector2.ONE * size_scale
	attach(root_node, root_node, holder, name)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load(RES + "frames/" + frames_id + ".tres")
	sprite.animation = &"idle"
	sprite.autoplay = "idle"
	sprite.centered = false
	sprite.position = -anchor
	attach(root_node, holder, sprite, "Sprite")
	return holder

func portal(root_node: ExplorationRoom, label: String, point: Vector2, destination: StringName, arrival: Vector2, radius := 140.0) -> void:
	var exit := WorldExit.new()
	exit.label = label
	exit.position = point
	exit.destination = destination
	exit.arrival = arrival
	exit.radius = radius
	root_node.exits.append(exit)
	var marker = load("res://scripts/environments/portal_marker.gd").new()
	marker.caption = label
	marker.font = preload("res://assets/fonts/m5x7.ttf")
	marker.position = point
	attach(root_node, root_node, marker, label.replace(" ", "") + "Gate")

func particles(root_node: Node2D, leaves: bool) -> void:
	var effect = load("res://scripts/environments/ambient_particles.gd").new()
	effect.region = Rect2(0, 0, 1800, 1000)
	effect.z_index = 20
	if leaves:
		effect.textures.assign([load(ART + "tiles_and_props/leaf_effects/leaf_one.png"), load(ART + "tiles_and_props/leaf_effects/leaf_two.png")])
		effect.amount = 46
		effect.particle_scale = 1.4
		effect.material = load(RES + "materials/falling_leaf.tres")
		effect.shadow_textures.assign([load(ART + "tiles_and_props/leaf_effects/leaf_one_shadow.png"), load(ART + "tiles_and_props/leaf_effects/leaf_two_shadow.png")])
	else:
		effect.amount = 44
		effect.particle_scale = 1.4
		effect.tint = Color(1, 0.8, 0.45, 0.4)
		effect.velocity = Vector2(5, -12)
	attach(root_node, root_node, effect, "Leaves" if leaves else "CaveMotes")

func room(id: String, name: String, grid: Array, columns: int, rows: int, palette: String, origin := Vector2.ZERO) -> ExplorationRoom:
	var root_node := ExplorationRoom.new()
	root_node.name = id.to_pascal_case()
	root_node.display_name = name
	root_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root_node.y_sort_enabled = true
	root_node.biome = &"forest" if palette == "village" else (&"shore" if id == "cave" else &"cave")
	root_node.music = load(ART + "music/" + ("firstbiome.ogg" if palette == "village" else "cave.ogg"))
	if palette == "village":
		root_node.ambience = load(ART + "sfx/ambient_biome1.ogg")
	if columns == 10:
		root_node.movement_bounds = Rect2(160, 180, 960, 660)
		root_node.camera_bounds = Rect2(0, 0, 1280, 1000)
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2(-2048, -2048), Vector2(4096, -2048), Vector2(4096, 4096), Vector2(-2048, 4096)])
	background.color = Color("302215") if palette == "village" else Color("170d15")
	background.z_index = -20
	attach(root_node, root_node, background, "Backdrop")
	var ground := TileMapLayer.new()
	ground.tile_set = load(RES + "tiles/" + palette + ".tres")
	ground.scale = Vector2(2, 2)
	ground.position = origin
	ground.z_index = -10
	for y in range(rows):
		for x in range(columns):
			var value := int(grid[y * columns + x])
			# The prototype includes three malformed two-digit map entries.
			value = {90: 9, 60: 6, 41: 14}.get(value, value)
			ground.set_cell(Vector2i(x, y), clampi(value - 1, 0, ground.tile_set.get_source_count() - 1), Vector2i.ZERO)
	attach(root_node, root_node, ground, "Ground")
	particles(root_node, palette == "village")
	return root_node

func build_title() -> void:
	var root_node := Node2D.new()
	root_node.name = "TitleArtwork"
	root_node.position = Vector2(0, 72)
	root_node.scale = Vector2(2, 2)
	root_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for index in [0, 1, 2, 3, 4, 5, 7, 8, 9, 10, 13]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture = load(ART + "title_screen/title_screen_backdrop/pixil_layer_%d.png" % index)
		if index in [7, 8]:
			sprite.modulate.a = 0.25
		attach(root_node, root_node, sprite, "Layer%d" % index)
	var logo := Sprite2D.new()
	logo.centered = false
	logo.texture = load(ART + "title_screen/title_screen_menu/pixil_layer_0.png")
	attach(root_node, root_node, logo, "ArtistLogo")
	var motes = load("res://scripts/environments/ambient_particles.gd").new()
	motes.region = Rect2(0, 0, 640, 360)
	motes.amount = 28
	motes.particle_scale = 0.7
	motes.velocity = Vector2(4, -8)
	motes.tint = Color(1, 0.9, 0.6, 0.4)
	attach(root_node, root_node, motes, "Motes")
	save_scene(root_node, "res://scenes/ui/title_artwork.tscn")

func build() -> void:
	replace_existing = OS.get_cmdline_user_args().has("--replace-generated")
	if FileAccess.file_exists(WORLD + "village.tscn") and not replace_existing:
		push_error("Authored rooms exist. Use --replace-generated only when intentionally rebuilding them.")
		quit(1)
		return
	make_frames("arthur", [[&"idle", "animations/updated_arthur_animations/arthur_idle", 6, true],
		[&"walk", "animations/updated_arthur_animations/arthur_walk", 10, true], [&"run", "animations/updated_arthur_animations/arthur_walk", 15, true],
		[&"attack", "animations/updated_arthur_animations/arthur_melee", 12, false], [&"ranged", "animations/updated_arthur_animations/arthur_ranged", 12, false],
		[&"hurt", "animations/updated_arthur_animations/arthur_hurt", 6, false]])
	make_frames("ker", [[&"idle", "animations/ker_idle", 5, true]])
	make_frames("npc_one", [[&"idle", "animations/npc_1_sprite", 4, true]])
	make_frames("npc_two", [[&"idle", "animations/npc_2", 4, true]])
	make_frames("lumen", [[&"idle", "animations/lumen_fly_sprites", 9, true]])
	make_frames("haze", [[&"idle", "animations/haze_combat_sprites/haze_idle_and_prep", 5, true, 0, 4],
		[&"prep", "animations/haze_combat_sprites/haze_idle_and_prep", 10, false, 4, 11], [&"attack", "animations/haze_combat_sprites/haze_slash", 12, false]])
	make_frames("thrantis", [[&"idle", "animations/thrantis_game_sprites/thrantis_sprites/thrantis_idle", 5, true],
		[&"attack", "animations/thrantis_game_sprites/thrantis_sprites/thrantis_attack", 12, false],
		[&"prep", "animations/thrantis_game_sprites/thrantis_sprites/thrantis_rage", 9, false]])
	make_frames("boat", [[&"idle", "tiles_and_props/props/beach_assets/boat", 4, true]])
	make_frames("puddle", [[&"idle", "tiles_and_props/current_tile_sets/beach_set/cave_puddles/cave_puddles", 7, true]])
	for id in ["arthur", "haze", "thrantis"]:
		make_frames(id + "_card", [[&"idle", "combat_cards/" + id + "_combat_card", 12, false]])
	make_tileset("village", "tiles_and_props/current_tile_sets/village_set", 10, [])
	make_tileset("cave", "tiles_and_props/current_tile_sets/beach_set", 16, [13, 14, 15])
	var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART + "reference_maps.json"))
	var village := room("village", "Autumn Village", reference.village.lists["grid list"], 18, 10, "village")
	# The opaque town-wall illustration is scenery, not walkable ground behind houses.
	village.movement_bounds = Rect2(70, 430, 1660, 490)
	prop(village, "TownWall", "tiles_and_props/props/forest_assets/town_wall.png", Vector2(900, 410))
	blocker(village, village, "TownBoundary", Vector2(900, 200), Vector2(1800, 420))
	blocker(village, village, "WestHouse", Vector2(600, 365), Vector2(180, 70))
	blocker(village, village, "EastHouse", Vector2(1160, 365), Vector2(180, 70))
	prop(village, "Well", "tiles_and_props/props/forest_assets/well.png", Vector2(850, 620), 1.5, true)
	prop(village, "ForegroundTree", "tiles_and_props/props/forest_assets/tree_1.png", Vector2(620, 1120), 2.0, true)
	prop(village, "EastTree", "tiles_and_props/props/forest_assets/tree_2.png", Vector2(1600, 850), 2.0, true)
	village.canopy_paths.assign([^"ForegroundTree/Sprite", ^"EastTree/Sprite"])
	actor(village, "VillagerOne", "npc_one", Vector2(1070, 460))
	actor(village, "VillagerTwo", "npc_two", Vector2(720, 900))
	portal(village, "Forest", Vector2(1140, 710), &"forest", Vector2(170, 710), 160)
	save_scene(village, WORLD + "village.tscn")
	var forest_grid: Array = []
	for y in range(10):
		for x in range(18):
			forest_grid.append(1 if (y in [6, 7] or (x in [14, 15] and y > 2)) else 2)
	var forest := room("forest", "Fluttering Grove", forest_grid, 18, 10, "village")
	for data in [["NorthTree", Vector2(300, 470), "tree_1"], ["NorthEastTree", Vector2(980, 430), "tree_2"],
		["CanopyWest", Vector2(450, 1000), "tree_1"], ["CanopyEast", Vector2(1500, 1000), "tree_2"]]:
		prop(forest, data[0], "tiles_and_props/props/forest_assets/" + data[2] + ".png", data[1], 2.0, true)
	forest.canopy_paths.assign([^"CanopyWest/Sprite", ^"CanopyEast/Sprite"])
	actor(forest, "Haze", "haze", Vector2(1450, 510))
	forest.encounter_id = &"haze"
	forest.encounter_position = Vector2(1450, 510)
	var lumen := actor(forest, "Lumen", "lumen", Vector2(650, 510), Vector2(65, 60), 1.0)
	lumen.set_script(load("res://scripts/environments/ambient_motion.gd"))
	portal(forest, "Village", Vector2(90, 710), &"village", Vector2(1080, 710), 130)
	portal(forest, "Cave", Vector2(1550, 350), &"cave", Vector2(700, 640))
	save_scene(forest, WORLD + "forest.tscn")
	var chunks: Array = reference.combatrooms.lists["mapped chunks"]
	var coast_grid: Array = []
	for index in range(0, chunks[0].length(), 2):
		coast_grid.append(chunks[0].substr(index, 2).to_int())
	var coast := room("cave", "Lantern Quay", coast_grid, 18, 10, "cave")
	var boat := actor(coast, "LanternBoat", "boat", Vector2(430, 620), Vector2(250, 179), 1.1)
	blocker(coast, boat, "Hull", Vector2(0, -30), Vector2(290, 60))
	actor(coast, "Haze", "haze", Vector2(1170, 650))
	coast.encounter_id = &"haze"
	coast.encounter_position = Vector2(1170, 650)
	for index in range(3):
		prop(coast, "Stalagmite%d" % index, "tiles_and_props/props/beach_assets/cave_thing.png", Vector2(1300 + index * 160, 420 + index * 100), 1.0, true)
	portal(coast, "Forest", Vector2(680, 820), &"forest", Vector2(1510, 430))
	portal(coast, "Cavern", Vector2(1500, 650), &"cavern", Vector2(340, 640))
	save_scene(coast, WORLD + "cave.tscn")
	for index in range(1, 3):
		var grid: Array = []
		for item in range(0, chunks[index].length(), 2):
			grid.append(chunks[index].substr(item, 2).to_int())
		var id := "cavern" if index == 1 else "depths"
		var chamber := room(id, "Ember Cavern" if index == 1 else "Sunken Chamber", grid, 10, 8, "cave", Vector2(140, 30))
		actor(chamber, "Puddle", "puddle", Vector2(780, 430), Vector2(50, 50), 1.2)
		prop(chamber, "Pillar", "tiles_and_props/props/beach_assets/cave_thing_3.png", Vector2(1000, 420), 0.8, true)
		portal(chamber, "Quay" if index == 1 else "Cavern", Vector2(250, 680), &"cave" if index == 1 else &"cavern", Vector2(1380, 650) if index == 1 else Vector2(950, 690), 100)
		if index == 1:
			actor(chamber, "Haze", "haze", Vector2(720, 630))
			chamber.encounter_id = &"haze"
			chamber.encounter_position = Vector2(720, 630)
			portal(chamber, "Depths", Vector2(1000, 680), &"depths", Vector2(340, 640), 100)
		else:
			actor(chamber, "Thrantis", "thrantis", Vector2(850, 360), Vector2(115, 158), 1.0)
			chamber.encounter_id = &"thrantis"
			chamber.encounter_position = Vector2(850, 430)
		save_scene(chamber, WORLD + id + ".tscn")
	build_title()
	for id in ["forest", "shore", "cave"]:
		var biome := BattleBiome.new()
		biome.id = StringName(id)
		biome.display_name = {"forest": "Fluttering Grove", "shore": "Lantern Quay", "cave": "Ember Cavern"}[id]
		biome.backdrop = load(WORLD + {"forest": "forest", "shore": "cave", "cave": "cavern"}[id] + ".tscn")
		biome.intact_tile = load(ART + "tiles_and_props/current_tile_sets/" + ("village_set/pixil_frame_0.png" if id == "forest" else ("beach_set/pixil_frame_10.png" if id == "shore" else "beach_set/pixil_frame_1.png")))
		biome.cracked_tile = preload("res://resources/combat/presentation/cracked_floor.tres")
		biome.tint = Color(0.65, 0.65, 0.65) if id == "cave" else Color(0.45, 0.45, 0.45)
		biome.music = load(ART + "music/raze.ogg")
		save_resource(biome, RES + "biomes/" + id + ".tres")
	print("Built native TileMapLayer rooms, original-frame animations, title layers and three battle biomes.")
	quit()
