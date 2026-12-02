class_name ContinuousWorld
extends Node2D

const CELL_SIZE := 50.0

@export var camera_bounds := Rect2(1200, 1650, 11850, 3550)

var bounds := Rect2()
var _floor: Dictionary[Vector2i, ExplorationRoom] = {}
var _obstacles: Array[Rect2] = []
var _navigation := AStarGrid2D.new()
var _puddles: Dictionary[Vector2i, Dictionary] = {}
var _terrain_image: Image
var _surface_materials: Array[ShaderMaterial] = []
var _surface_time := 0.0
var _puddle_contact_position := Vector2.ZERO
var _puddle_contact_active := false
var _puddle_contact_strength := 0.0
var _rune_gates: Array[RuneGate] = []

func _ready() -> void:
	for child in get_children():
		if child is RuneGate:
			_rune_gates.append(child)
			child.gate_changed.connect(_refresh_gate_navigation.bind(child))
	var first := true
	var terrain: TileSet
	for child in get_children():
		if not child is ExplorationRoom:
			continue
		var ground: TileMapLayer = child.get_node("Ground")
		if terrain == null:
			terrain = ground.tile_set.duplicate(true)
			var atlas := terrain.get_source(0) as TileSetAtlasSource
			var materials := {}
			for index in range(atlas.get_tiles_count()):
				var tile := atlas.get_tile_data(atlas.get_tile_id(index), 0)
				if tile.material is ShaderMaterial:
					var id := tile.material.get_instance_id()
					if not materials.has(id):
						materials[id] = tile.material.duplicate()
						materials[id].set_shader_parameter("animation_time", 0.0)
						_surface_materials.append(materials[id])
					tile.material = materials[id]
		ground.tile_set = terrain
		if _terrain_image == null:
			var source := ground.tile_set.get_source(0) as TileSetAtlasSource
			_terrain_image = source.texture.get_image()
		for cell in ground.get_used_cells():
			var data := ground.get_cell_tile_data(cell)
			var point := ground.to_global(ground.map_to_local(cell))
			var id := _cell(point)
			if child.name in [&"Cavern", &"Depths"] and data != null and data.get_custom_data("puddle"):
				_puddles[id] = {"ground": ground, "cell": cell}
			if data != null and data.get_custom_data("walkable"):
				_floor[id] = child
		for collision in child.find_children("*", "CollisionShape2D", true, false):
			if collision.shape is RectangleShape2D:
				var size: Vector2 = collision.shape.size
				_obstacles.append(collision.global_transform * Rect2(-size * 0.5, size))
	_build_puddle_mask()
	_clear_join_limits()
	for cell in _floor:
		var rect := Rect2(Vector2(cell) * CELL_SIZE, Vector2.ONE * CELL_SIZE)
		bounds = rect if first else bounds.merge(rect)
		first = false
	assert(not _floor.is_empty(), "A continuous world needs area scenes with walkable Ground tiles")
	_navigation.region = Rect2i(Vector2i(bounds.position / CELL_SIZE), Vector2i(bounds.size / CELL_SIZE))
	_navigation.cell_size = Vector2.ONE * CELL_SIZE
	_navigation.offset = Vector2.ONE * CELL_SIZE * 0.5
	_navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_navigation.update()
	_navigation.fill_solid_region(_navigation.region)
	for cell in _floor:
		var point := _navigation.get_point_position(cell)
		var blocked := _blocks_navigation(point)
		_navigation.set_point_solid(cell, blocked)
	_soften_join_corners()

func _clear_join_limits() -> void:
	# Independently authored rooms can retain an invisible outer wall over a
	# neighbour's floor. Clear only black Limits cells on shared walkable joins;
	# never repaint Ground or remove scenery/ordinary perimeter collisions.
	for room in get_children():
		if not room is ExplorationRoom:
			continue
		var limits := room.get_node_or_null("Limits") as TileMapLayer
		if limits == null:
			continue
		for cell in limits.get_used_cells():
			if limits.get_cell_source_id(cell) != 0 or limits.get_cell_atlas_coords(cell) != Vector2i(6, 4):
				continue
			var world_cell := _cell(limits.to_global(limits.map_to_local(cell)))
			if not _floor.has(world_cell) or _floor[world_cell] == room:
				continue
			for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _floor.get(world_cell + direction) == room:
					limits.erase_cell(cell)
					break

func _soften_join_corners() -> void:
	# A one-tile height change at a room join leaves a square black boundary
	# corner beside otherwise open floor. Arthur's footprint catches that lip
	# before his feet cross the scene boundary. Bevel only those exposed corners;
	# authored tile payloads, walkability, props and ordinary walls stay intact.
	var variants: Dictionary[Vector2i, int] = {}
	for left: Vector2i in _floor:
		var right := left + Vector2i.RIGHT
		if not _floor.has(right) or _floor[left] == _floor[right]:
			continue
		for side in [Vector2i.UP, Vector2i.DOWN]:
			if _floor.has(left + side) and not _floor.has(right + side):
				_bevel_join_boundary(_floor[right], right + side, Vector2i(-1, -side.y), variants)
			elif _floor.has(right + side) and not _floor.has(left + side):
				_bevel_join_boundary(_floor[left], left + side, Vector2i(1, -side.y), variants)

func _bevel_join_boundary(room: ExplorationRoom, world_cell: Vector2i, corner: Vector2i, variants: Dictionary[Vector2i, int]) -> void:
	var ground: TileMapLayer = room.get_node("Ground")
	var cell := ground.local_to_map(ground.to_local(Vector2(world_cell) * CELL_SIZE + Vector2.ONE * CELL_SIZE * 0.5))
	var source_id := ground.get_cell_source_id(cell)
	var atlas := ground.get_cell_atlas_coords(cell)
	# Only the solid black boundary tile, never water, pits, wheat or props.
	if source_id != 0 or atlas != Vector2i(6, 4) or ground.get_cell_alternative_tile(cell) != 0:
		return
	var source := ground.tile_set.get_source(source_id) as TileSetAtlasSource
	if not variants.has(corner):
		var alternative := source.create_alternative_tile(atlas)
		var original := source.get_tile_data(atlas, 0)
		var data := source.get_tile_data(atlas, alternative)
		for property in [&"texture_origin", &"material", &"modulate", &"z_index", &"y_sort_origin"]:
			data.set(property, original.get(property))
		var vertices := PackedVector2Array([Vector2(-25, -25), Vector2(25, -25), Vector2(25, 25), Vector2(-25, 25)])
		var points := PackedVector2Array()
		for index in range(vertices.size()):
			var vertex := vertices[index]
			if vertex == Vector2(corner) * CELL_SIZE * 0.5:
				points.append(vertex.move_toward(vertices[(index + 3) % 4], 16.0))
				points.append(vertex.move_toward(vertices[(index + 1) % 4], 16.0))
			else:
				points.append(vertex)
		data.set_collision_polygons_count(0, 1)
		data.set_collision_polygon_points(0, 0, points)
		variants[corner] = alternative
	ground.set_cell(cell, source_id, atlas, variants[corner])

func _build_puddle_mask() -> void:
	if _puddles.is_empty():
		return
	var first: Vector2i = _puddles.keys()[0]
	var region := Rect2i(first, Vector2i.ONE)
	for cell in _puddles:
		region = region.merge(Rect2i(cell, Vector2i.ONE))
	region = region.grow(1)
	# One texel per two world pixels. Build from actual edited tile instances,
	# not atlas neighbours, so rims never draw false lines across tile seams.
	var mask := Image.create(region.size.x * 25, region.size.y * 25, false, Image.FORMAT_R8)
	mask.fill(Color.BLACK)
	var tiles := {}
	var wet_tiles := {}
	for cell in _puddles:
		var record: Dictionary = _puddles[cell]
		var ground: TileMapLayer = record.ground
		var atlas := ground.get_cell_atlas_coords(record.cell)
		var alternative := ground.get_cell_alternative_tile(record.cell)
		var key := Vector3i(atlas.x, atlas.y, alternative)
		if not tiles.has(key):
			var tile := Image.create(25, 25, false, Image.FORMAT_R8)
			wet_tiles[key] = false
			for y in range(25):
				for x in range(25):
					var pixel := Vector2i(x * 2 + 1, y * 2 + 1)
					if alternative & TileSetAtlasSource.TRANSFORM_TRANSPOSE:
						pixel = Vector2i(pixel.y, pixel.x)
					if alternative & TileSetAtlasSource.TRANSFORM_FLIP_H:
						pixel.x = 49 - pixel.x
					if alternative & TileSetAtlasSource.TRANSFORM_FLIP_V:
						pixel.y = 49 - pixel.y
					var color := _terrain_image.get_pixelv(atlas * 50 + pixel)
					var wet := color.b > color.r * 1.3 and color.b > color.g * 1.3 and color.b > 20.0 / 255.0
					if wet:
						wet_tiles[key] = true
					tile.set_pixel(x, y, Color.WHITE if wet else Color.BLACK)
			tiles[key] = tile
		# Purple pools are shallow floor now. Do not open blue deep-water tiles
		# which happen to share the old "puddle" authoring tag.
		if wet_tiles[key]:
			_floor[cell] = ground.get_parent() as ExplorationRoom
		mask.blit_rect(tiles[key], Rect2i(0, 0, 25, 25), (cell - region.position) * 25)
	var texture := ImageTexture.create_from_image(mask)
	for surface in _surface_materials:
		if surface.shader.resource_path.ends_with("puddle_surface.gdshader"):
			surface.set_shader_parameter("puddle_mask", texture)
			surface.set_shader_parameter("mask_origin", Vector2(region.position) * CELL_SIZE)
			surface.set_shader_parameter("mask_extent", Vector2(region.size) * CELL_SIZE)
			surface.set_shader_parameter("use_world_mask", true)

func _blocks_navigation(point: Vector2) -> bool:
	for gate in _rune_gates:
		if gate.is_locked() and gate.barrier_rect().grow(16.0).has_point(point):
			return true
	for footprint in _obstacles:
		var obstacle := footprint.grow(16)
		if obstacle.has_point(point):
			return true
		var distance := point.distance_squared_to(obstacle.get_center())
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var other: Vector2 = point + direction * CELL_SIZE
			if distance > other.distance_squared_to(obstacle.get_center()):
				continue
			var crosses: bool
			if direction.x == 0:
				crosses = point.x >= obstacle.position.x and point.x < obstacle.end.x and maxf(point.y, other.y) >= obstacle.position.y and minf(point.y, other.y) < obstacle.end.y
			else:
				crosses = point.y >= obstacle.position.y and point.y < obstacle.end.y and maxf(point.x, other.x) >= obstacle.position.x and minf(point.x, other.x) < obstacle.end.x
			if crosses:
				return true
	return false

func set_encounter_progress(completed: Dictionary, animate := true) -> void:
	for gate in _rune_gates:
		gate.set_progress(bool(completed.get(gate.encounter_id, false)),
			bool(completed.get(gate.return_encounter_id, false)), animate)

func update_gate_proximity(point: Vector2) -> void:
	for gate in _rune_gates:
		gate.update_player(point)

func gate_hint_at(point: Vector2) -> String:
	var nearest: RuneGate
	var distance := 180.0
	for gate in _rune_gates:
		var candidate := point.distance_to(gate.global_position)
		if gate.is_locked() and candidate < distance:
			nearest = gate
			distance = candidate
	if nearest == null:
		return ""
	return "Finish %s's fight · win or lose opens this seal" % str(nearest.required_encounter()).capitalize()

func get_gate_states() -> Dictionary:
	var result := {}
	for gate in _rune_gates:
		result[str(gate.name)] = gate.get_state()
	return result

func _refresh_gate_navigation(gate: RuneGate) -> void:
	# Gate bodies are live obstacles, not entries in the cached scenery list.
	# Refresh only their nearby cells so unlocking never leaves an invisible wall.
	var region := gate.barrier_rect().grow(CELL_SIZE + 16.0)
	var first := _cell(region.position)
	var last := _cell(region.end)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if _navigation.region.has_point(cell):
				_navigation.set_point_solid(cell, not _floor.has(cell) or _blocks_navigation(_navigation.get_point_position(cell)))

func _process(delta: float) -> void:
	_surface_time += delta
	_puddle_contact_strength = move_toward(_puddle_contact_strength, 1.0 if _puddle_contact_active else 0.0, delta * 6.0)
	for surface in _surface_materials:
		surface.set_shader_parameter("animation_time", _surface_time)
		if surface.shader.resource_path.ends_with("puddle_surface.gdshader"):
			surface.set_shader_parameter("player_position", _puddle_contact_position)
			surface.set_shader_parameter("player_contact", _puddle_contact_strength)

func update_puddle_contact(point: Vector2, grounded: bool) -> void:
	_puddle_contact_active = grounded and is_puddle(point)
	if _puddle_contact_active:
		_puddle_contact_position = point

func room_at(point: Vector2) -> ExplorationRoom:
	return _floor.get(_cell(point))

func is_walkable(point: Vector2) -> bool:
	if not _floor.has(_cell(point)):
		return false
	for gate in _rune_gates:
		if gate.is_locked() and gate.barrier_rect().grow(0.5).has_point(point):
			return false
	for obstacle in _obstacles:
		if obstacle.grow(0.5).has_point(point):
			return false
	return true

func is_puddle(point: Vector2) -> bool:
	var record: Dictionary = _puddles.get(_cell(point), {})
	if record.is_empty():
		return false
	var ground: TileMapLayer = record.ground
	var local := ground.to_local(point)
	var pixel := Vector2i(floori(fposmod(local.x, CELL_SIZE)), floori(fposmod(local.y, CELL_SIZE)))
	var alternative := ground.get_cell_alternative_tile(record.cell)
	if alternative & TileSetAtlasSource.TRANSFORM_TRANSPOSE:
		pixel = Vector2i(pixel.y, pixel.x)
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_H:
		pixel.x = 49 - pixel.x
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_V:
		pixel.y = 49 - pixel.y
	var color := _terrain_image.get_pixelv(ground.get_cell_atlas_coords(record.cell) * 50 + pixel)
	return color.a > 0 and color.b > color.r * 1.3 and color.b > color.g * 1.3 and color.b > 20.0 / 255.0

func constrain_position(point: Vector2, previous: Vector2) -> Vector2:
	if is_walkable(point):
		return point
	if is_walkable(previous):
		return previous
	return _navigation.get_point_position(_nearest_cell(point))

func path_between(start: Vector2, destination: Vector2) -> PackedVector2Array:
	return _navigation.get_point_path(_nearest_cell(start), _nearest_cell(destination))

func update_occlusion(point: Vector2, delta: float) -> void:
	for child in get_children():
		if child is ExplorationRoom:
			child.update_occlusion(point, delta)

func _cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / CELL_SIZE), floori(point.y / CELL_SIZE))

func _nearest_cell(point: Vector2) -> Vector2i:
	var closest := _cell(point)
	if _floor.has(closest) and not _navigation.is_point_solid(closest):
		return closest
	var distance := INF
	for cell in _floor:
		if _navigation.is_point_solid(cell):
			continue
		var candidate := point.distance_squared_to(_navigation.get_point_position(cell))
		if candidate < distance:
			distance = candidate
			closest = cell
	return closest
