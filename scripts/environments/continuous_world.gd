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
var _room_bounds: Dictionary[ExplorationRoom, Rect2] = {}

func _ready() -> void:
	var first := true
	var terrain: TileSet
	for child in get_children():
		if not child is ExplorationRoom:
			continue
		var ground: TileMapLayer = child.get_node("Ground")
		var used := ground.get_used_rect()
		_room_bounds[child as ExplorationRoom] = Rect2(ground.to_global(Vector2(used.position) * CELL_SIZE), Vector2(used.size) * CELL_SIZE)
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
	# Tiny (one/two tile) puddles keep their old safe-ground constraint.
	var pending := _puddles.duplicate()
	while not pending.is_empty():
		var group: Array[Vector2i] = []
		var queue: Array[Vector2i] = [pending.keys()[0]]
		pending.erase(queue[0])
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			group.append(cell)
			for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = cell + direction
				if pending.has(next):
					pending.erase(next)
					queue.append(next)
		if group.size() <= 2:
			for cell in group:
				_puddles.erase(cell)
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
		var blocked := _puddles.has(cell) or _blocks_navigation(point)
		_navigation.set_point_solid(cell, blocked)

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
	for cell in _puddles:
		var record: Dictionary = _puddles[cell]
		var ground: TileMapLayer = record.ground
		var atlas := ground.get_cell_atlas_coords(record.cell)
		var alternative := ground.get_cell_alternative_tile(record.cell)
		var key := Vector3i(atlas.x, atlas.y, alternative)
		if not tiles.has(key):
			var tile := Image.create(25, 25, false, Image.FORMAT_R8)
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
					tile.set_pixel(x, y, Color.WHITE if wet else Color.BLACK)
			tiles[key] = tile
		mask.blit_rect(tiles[key], Rect2i(0, 0, 25, 25), (cell - region.position) * 25)
	var texture := ImageTexture.create_from_image(mask)
	for surface in _surface_materials:
		if surface.shader.resource_path.ends_with("puddle_surface.gdshader"):
			surface.set_shader_parameter("puddle_mask", texture)
			surface.set_shader_parameter("mask_origin", Vector2(region.position) * CELL_SIZE)
			surface.set_shader_parameter("mask_extent", Vector2(region.size) * CELL_SIZE)
			surface.set_shader_parameter("use_world_mask", true)

func _blocks_navigation(point: Vector2) -> bool:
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

func _process(delta: float) -> void:
	_surface_time += delta
	for surface in _surface_materials:
		surface.set_shader_parameter("animation_time", _surface_time)

func room_at(point: Vector2) -> ExplorationRoom:
	return _floor.get(_cell(point))

func camera_region(point: Vector2, viewport_size: Vector2) -> Rect2:
	var room := room_at(point)
	if room == null:
		return bounds
	var region: Rect2 = _room_bounds[room]
	var reach := viewport_size.x / 1.25 * 0.5
	# Anticipate a narrower neighbour before crossing its seam. Horizontal
	# context can span scene instances, but the frame fits their common height.
	for other: Rect2 in _room_bounds.values():
		if other.end.x < point.x - reach or other.position.x > point.x + reach:
			continue
		if point.y < other.position.y or point.y >= other.end.y:
			continue
		var top := maxf(region.position.y, other.position.y)
		var bottom := minf(region.end.y, other.end.y)
		var left := minf(region.position.x, other.position.x)
		var right := maxf(region.end.x, other.end.x)
		region = Rect2(left, top, right - left, bottom - top)
	return region

func is_walkable(point: Vector2) -> bool:
	if not _floor.has(_cell(point)) or is_lethal_puddle(point):
		return false
	for obstacle in _obstacles:
		if obstacle.grow(0.5).has_point(point):
			return false
	return true

func is_lethal_puddle(point: Vector2) -> bool:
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
