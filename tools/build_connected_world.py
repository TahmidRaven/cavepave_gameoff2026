"""Split the artist's untouched level into native, continuously joined area scenes.

Only explicitly generated files under world/connected and the connected TileSet
are overwritten. Source PNGs and scenes/level_design.tscn are never rewritten.
"""
from __future__ import annotations

import base64
import argparse
import heapq
import math
from pathlib import Path
import re
import struct
from functools import lru_cache

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
CELL = 50
SOURCE_AREAS = [
    ("Cave", 1400, 3300, "Lantern Quay", "shore", (2350, 3750), (2100, 3650), "haze"),
    ("Cavern", 3300, 6000, "Ember Cavern", "cave", (4375, 3625), (4800, 4000), "haze"),
    ("Depths", 6000, 8150, "Sunken Chambers", "cave", (6900, 3150), (7500, 3200), "thrantis"),
    ("Village", 8150, 9500, "Autumn Village", "forest", (9125, 2325), None, ""),
    ("Forest", 9500, 10450, "Fluttering Grove", "forest", (10025, 2675), (10175, 2325), "haze"),
    ("WheatMaze", 10450, 11400, "Wheat Maze", "forest", (10825, 3025), None, ""),
    ("WheatField", 11400, 12900, "Wheat Field", "forest", (12025, 2975), None, ""),
]

# The source editor separates 10x7 village chunks by one tile. These gutters
# are authoring space, not traversable terrain or bottomless pits.
OUTDOOR_FIRST_COLUMN = 165
OUTDOOR_SPACER_COLUMNS = (175, 186, 197, 208, 227)
VILLAGE_SPACER_ROWS = (47, 55, 63)
CAVE_SPACER_COLUMNS = (65, 76, 87, 98, 109, 120, 131, 142, 153, 164)
CAVE_SPACER_ROWS = (47, 55, 63, 71, 79, 87, 95)


def outdoor_position(point):
    x, y = point
    column, row = math.floor(x / CELL), math.floor(y / CELL)
    if column < OUTDOOR_FIRST_COLUMN:
        return point
    return (x - CELL * sum(gutter < column for gutter in OUTDOOR_SPACER_COLUMNS),
             y - CELL * sum(gutter < row for gutter in VILLAGE_SPACER_ROWS) if column < 209 else y - 2 * CELL)


def stitched_position(point):
    """Compose the approved full-map preview after the outdoor compaction."""
    x, y = outdoor_position(point)
    column, row = math.floor(x / CELL), math.floor(y / CELL)
    shift_y = (200 if column < 66 else
               CELL * sum(gutter < row for gutter in CAVE_SPACER_ROWS) if column < 165 else 100)
    return x - CELL * sum(gutter < column for gutter in CAVE_SPACER_COLUMNS), y - shift_y


def is_layout_gutter(cell):
    x, y = cell
    if x >= OUTDOOR_FIRST_COLUMN and (x in OUTDOOR_SPACER_COLUMNS or x < 209 and y in VILLAGE_SPACER_ROWS):
        return True
    x, y = outdoor_position((x * CELL, y * CELL))
    column, row = round(x / CELL), round(y / CELL)
    return column in CAVE_SPACER_COLUMNS or 66 <= column < 165 and row in CAVE_SPACER_ROWS


AREAS = [(name, round(stitched_position((start, 1800))[0]), round(stitched_position((end, 1800))[0]),
          title, biome, stitched_position(arrival), stitched_position(encounter) if encounter else None, opponent)
         for name, start, end, title, biome, arrival, encounter, opponent in SOURCE_AREAS]


def vector(point):
    return f"Vector2({point[0]:.8f}, {point[1]:.8f})"


def area_for(x):
    return next((a for a in AREAS if x < a[2]), AREAS[-1])


def neighbours(point):
    x, y = point
    return [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]


def inside(point, rect, padding=0):
    x, y = point
    left, top, width, height = rect
    return left-padding <= x < left+width+padding and top-padding <= y < top+height+padding


def write(path, text):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text, encoding="utf-8")


def build():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--replace-generated", action="store_true", help="Explicitly overwrite the generated connected scenes and their manual edits")
    args = parser.parse_args()
    if (ROOT / "scenes/world/connected_world.tscn").exists() and not args.replace_generated:
        raise SystemExit("Preserving authored scenes. Rerun with --replace-generated only to intentionally replace manual edits.")
    original = (ROOT / "scenes/level_design.tscn").read_text(encoding="utf-8")
    textures = dict((key, path) for path, key in re.findall(r'\[ext_resource[^\n]*path="res://([^"]+)" id="([^"]+)"', original))
    images = {key: Image.open(ROOT / path).convert("RGBA") for key, path in textures.items()}
    raw = base64.b64decode(re.search(r'tile_map_data = PackedByteArray\("([^"]+)"\)', original)[1])
    assert raw[:2] == b"\0\0" and (len(raw) - 2) % 12 == 0
    cells = {}
    transforms = {}
    trimmed_filler = 0
    for offset in range(2, len(raw), 12):
        x, y, source, ax, ay, alternative = struct.unpack_from("<hhHHHH", raw, offset)
        assert source == 0 and alternative & ~28672 == 0
        if is_layout_gutter((x, y)):
            # Only empty black cave gutters and generic outdoor leaf filler.
            # Generated old doorway tiles are intentionally not carried forward.
            assert (ax, ay, alternative) in {(4, 2, 0), (6, 4, 0)}, "A layout gutter contains authored terrain that needs review"
            trimmed_filler += 1
            continue
        shifted = stitched_position((x * CELL, y * CELL))
        cell = (round(shifted[0] / CELL), round(shifted[1] / CELL))
        assert cell not in cells, "Stitching must never overlap authored tiles"
        cells[cell] = (ax, ay)
        transforms[cell] = alternative
    atlas = images["1_c4s5r"]
    walkable_atlas = set()
    for y in range(5):
        for x in range(10):
            red, green, blue, alpha = atlas.getpixel((x*CELL+25, y*CELL+25))
            if alpha and (red > 80 and red > blue or red > 35 and red > green*3 and red > blue*3):
                walkable_atlas.add((x, y))
    # Coastline tiles have water across their centres; only the full sandy tile is safe.
    walkable_atlas -= {(2, 0), (3, 0)}
    puddle_atlas = {(x, y) for y in range(5) for x in range(10)
                    if any(a and b > r * 1.3 and b > g * 1.3 and b > 20
                           for r, g, b, a in atlas.crop((x*CELL, y*CELL, (x+1)*CELL, (y+1)*CELL)).getdata())}
    props = []
    obstacles = []
    for match in re.finditer(r'\[node name="([^"]+)" type="Sprite2D" parent="([^"]+)"[^\n]*\]\n([^\[]*)', original):
        name, parent, settings = match.groups()
        texture = re.search(r'texture = ExtResource\("([^"]+)"\)', settings)[1]
        position = tuple(map(float, re.search(r'position = Vector2\(([^,]+), ([^)]+)\)', settings).groups()))
        scale_match = re.search(r'scale = Vector2\(([^,]+), ([^)]+)\)', settings)
        scale = tuple(map(float, scale_match.groups())) if scale_match else (1.0, 1.0)
        rotation_match = re.search(r'rotation = ([^\n]+)', settings)
        rotation = float(rotation_match[1]) if rotation_match else 0.0
        flip = "flip_h = true" in settings
        image = images[texture]
        left, top, right, bottom = image.getbbox()
        if flip:
            left, right = image.width-right, image.width-left
        corners = [((x-image.width/2)*scale[0], (y-image.height/2)*scale[1]) for x in (left,right) for y in (top,bottom)]
        transformed = [(position[0]+math.cos(rotation)*x-math.sin(rotation)*y,
                        position[1]+math.sin(rotation)*x+math.cos(rotation)*y) for x,y in corners]
        x0, y0 = min(x for x,y in transformed), min(y for x,y in transformed)
        bounds = (x0, y0, max(x for x,y in transformed)-x0, max(y for x,y in transformed)-y0)
        anchor = (bounds[0]+bounds[2]/2, bounds[1]+bounds[3])
        shifted_anchor = stitched_position(anchor)
        shift = (shifted_anchor[0]-anchor[0], shifted_anchor[1]-anchor[1])
        position = (position[0]+shift[0], position[1]+shift[1])
        bounds = (bounds[0]+shift[0], bounds[1]+shift[1], bounds[2], bounds[3])
        anchor = shifted_anchor
        if texture.startswith(("16_", "17_", "18_", "19_")):
            blocker = bounds
        elif texture.startswith(("5_", "7_")):
            blocker = bounds
        elif texture.startswith("14_"):
            # Wheat is a maze wall, not a canopy with a small root collider.
            # Its 60px art overhangs a full 50px grid footprint by about 10px.
            blocker = (math.floor(anchor[0] / CELL) * CELL,
                       round(anchor[1] / CELL) * CELL - CELL, CELL, CELL)
        else:
            width = min(110 if texture.startswith(("5_", "6_", "7_")) else 45, bounds[2]*0.65)
            height = 24 if texture.startswith(("5_", "6_", "7_")) else 14
            blocker = (anchor[0]-width/2, anchor[1]-height, width, height)
        obstacles.append(blocker)
        props.append(dict(name=re.sub(r"[^A-Za-z0-9_]", "", parent)+"_"+name, texture=texture,
                          position=position, scale=scale, rotation=rotation, flip=flip, anchor=anchor, blocker=blocker, bounds=bounds))

    @lru_cache(maxsize=None)
    def blocked(cell):
        point = (cell[0]*CELL+25, cell[1]*CELL+25)
        for rect in obstacles:
            if inside(point, rect, 16):
                return True
            left, top, width, height = rect
            left, top, right, bottom = left-16, top-16, left+width+16, top+height+16
            center = (left+right)/2, (top+bottom)/2
            distance = sum((point[i]-center[i])**2 for i in range(2))
            for dx, dy in [(-CELL, 0), (CELL, 0), (0, -CELL), (0, CELL)]:
                other = point[0]+dx, point[1]+dy
                # A thin prop can lie between two otherwise safe cell centres.
                # Remove the nearer endpoint so navigation never cuts through it.
                if distance > sum((other[i]-center[i])**2 for i in range(2)):
                    continue
                crosses = (left <= point[0] < right and max(point[1], other[1]) >= top and min(point[1], other[1]) < bottom) if dx == 0 else (top <= point[1] < bottom and max(point[0], other[0]) >= left and min(point[0], other[0]) < right)
                if crosses:
                    return True
        return False

    floor = {cell for cell, tile in cells.items() if tile in walkable_atlas}
    # Keep routing away from mixed red/purple edge tiles as well as pool centres.
    navigation = {cell for cell in floor if cells[cell] not in puddle_atlas and not blocked(cell)}
    original_floor = floor.copy()

    def flood(seed):
        reached, queue = {seed}, [seed]
        while queue:
            for n in neighbours(queue.pop()):
                if n in navigation and n not in reached:
                    reached.add(n)
                    queue.append(n)
        return reached

    seed_position = stitched_position((9225, 2675))
    seed = min(navigation, key=lambda p: (p[0]*CELL+25-seed_position[0])**2+(p[1]*CELL+25-seed_position[1])**2)
    connected = flood(seed)
    joins = 0
    while navigation - connected:
        distance = {p: 0 for p in connected}
        previous = {}
        queue = [(0, p) for p in sorted(connected)]
        heapq.heapify(queue)
        found = None
        while queue:
            cost, point = heapq.heappop(queue)
            if cost != distance[point]:
                continue
            if point in navigation and point not in connected:
                found = point
                break
            for n in neighbours(point):
                if not (27 <= n[0] <= 258 and 36 <= n[1] <= 101) or blocked(n):
                    continue
                tile = cells.get(n)
                if tile in puddle_atlas:
                    continue
                if tile is not None and tile not in walkable_atlas and tile != (6, 4):
                    continue
                total = cost + (0 if n in navigation else 1)
                if total < distance.get(n, float("inf")):
                    distance[n] = total
                    previous[n] = point
                    heapq.heappush(queue, (total, n))
        assert found is not None, "An area cannot be joined without crossing water/pits or a solid prop"
        while found not in connected:
            if found not in navigation:
                area = area_for(found[0]*CELL)
                cells[found] = (5, 2) if area[4] == "forest" else ((4, 0) if area[0] == "Cave" else (4, 1))
                transforms[found] = 0
                navigation.add(found)
                floor.add(found)
            found = previous[found]
        connected = flood(seed)
        joins += 1
    assert connected == navigation
    guards = {n for p in floor for n in neighbours(p) if n not in cells}
    print(f"Connected {joins+1} floor sections with {len(floor-original_floor)} bridge/door tiles; preserved {len(props)} source props.")
    print(f"Stitched outdoor and cave chamber gutters; trimmed {trimmed_filler} black/leaf spacer cells, preserving hazard tiles.")

    # Valid atlas entries only: the source scene contains unused 31x31 entries for a 10x10 image.
    tileset = ['[gd_resource type="TileSet" format=3]',
               '[ext_resource type="Texture2D" path="res://assets/tiles/terrain/TileSet.png" id="art"]',
               '[ext_resource type="Material" path="res://resources/cavepave/materials/puddle_surface.tres" id="puddle"]',
               '[ext_resource type="Material" path="res://resources/cavepave/materials/shoreline_surface.tres" id="shore"]',
               '[sub_resource type="TileSetAtlasSource" id="atlas"]', 'texture = ExtResource("art")',
               'texture_region_size = Vector2i(50, 50)']
    for y in range(5):
        for x in range(10):
            key = f"{x}:{y}/0"
            tileset += [f"{key} = 0", f"{key}/custom_data_0 = {'true' if (x,y) in walkable_atlas else 'false'}",
                        f"{key}/custom_data_1 = {'true' if (x,y) in puddle_atlas else 'false'}"]
            if (x, y) not in walkable_atlas and (x, y) not in puddle_atlas:
                tileset += [f"{key}/physics_layer_0/polygon_0/points = PackedVector2Array(-25, -25, 25, -25, 25, 25, -25, 25)"]
            if (x, y) in puddle_atlas:
                tileset += [f'{key}/material = ExtResource("puddle")']
            elif y == 0 and x < 4 or (x, y) == (5, 1):
                tileset += [f'{key}/material = ExtResource("shore")']
    tileset += ['[resource]', 'tile_size = Vector2i(50, 50)', 'physics_layer_0/collision_layer = 1',
                'custom_data_layer_0/name = "walkable"', 'custom_data_layer_0/type = 1',
                'custom_data_layer_1/name = "puddle"', 'custom_data_layer_1/type = 1', 'sources/0 = SubResource("atlas")']
    write("resources/cavepave/tiles/connected.tres", "\n\n".join(tileset)+"\n")

    def nearest(point, area):
        candidates = (p for p in navigation if area_for(p[0]*CELL)[0] == area[0])
        cell = min(candidates, key=lambda p: ((p[0]*CELL+25-point[0])**2+(p[1]*CELL+25-point[1])**2, p))
        return (cell[0]*CELL+25, cell[1]*CELL+25)

    arrivals = {}
    for area in AREAS:
        name, start, end, title, biome, arrival, encounter, opponent = area
        origin = (start, 1800)
        local = lambda p: (p[0]-origin[0], p[1]-origin[1])
        arrivals[name] = nearest(arrival, area)
        selected = [p for p in props if area_for(p["anchor"][0])[0] == name]
        text = ['[gd_scene format=3]',
                '[ext_resource type="Script" path="res://scripts/environments/exploration_room.gd" id="room"]',
                '[ext_resource type="TileSet" path="res://resources/cavepave/tiles/connected.tres" id="tiles"]',
                f'[ext_resource type="AudioStream" path="res://assets/cavepave/music/{"firstbiome" if biome == "forest" else "cave"}.ogg" id="music"]']
        for key, path in textures.items():
            if key in {p["texture"] for p in selected}:
                text.append(f'[ext_resource type="Texture2D" path="res://{path}" id="{key}"]')
        outdoor = biome == "forest"
        if outdoor:
            text += ['[ext_resource type="AudioStream" path="res://assets/cavepave/sfx/ambient_biome1.ogg" id="ambience"]',
                     '[ext_resource type="Script" path="res://scripts/environments/canopy_wind.gd" id="wind"]',
                     '[ext_resource type="Material" path="res://resources/cavepave/materials/canopy_wind.tres" id="wind_material"]',
                     '[ext_resource type="Material" path="res://resources/cavepave/materials/falling_leaf.tres" id="leaf_material"]']
            for key, file in [("leaf1", "leaf_one"), ("leaf2", "leaf_two"), ("shadow1", "leaf_one_shadow"), ("shadow2", "leaf_two_shadow")]:
                text.append(f'[ext_resource type="Texture2D" path="res://assets/cavepave/tiles_and_props/leaf_effects/{file}.png" id="{key}"]')
        text += ['[ext_resource type="Script" path="res://scripts/environments/ambient_particles.gd" id="particles"]']
        if opponent:
            text += [f'[ext_resource type="SpriteFrames" path="res://resources/cavepave/frames/{opponent}.tres" id="challenger"]']
        if name == "Village":
            text += ['[ext_resource type="PackedScene" path="res://scenes/characters/ker.tscn" id="ker"]',
                     '[ext_resource type="SpriteFrames" path="res://resources/cavepave/frames/ker.tres" id="ker_frames"]']
        for i, prop in enumerate(selected):
            text += [f'[sub_resource type="RectangleShape2D" id="shape_{i}"]', 'size = '+vector(prop["blocker"][2:])]
        canopy = [f'NodePath("{p["name"]}/Sprite")' for p in selected if not p["texture"].startswith(("14_", "16_", "17_", "18_", "19_"))]
        text += [f'[node name="{name}" type="Node2D"]', 'y_sort_enabled = true', 'texture_filter = 1', 'script = ExtResource("room")',
                 f'display_name = "{title}"', f'biome = &"{biome}"', 'music = ExtResource("music")',
                 f'movement_bounds = Rect2(0, 0, {end-start}, 3300)', 'canopy_paths = Array[NodePath](['+", ".join(canopy)+'])']
        if outdoor:
            text += ['ambience = ExtResource("ambience")']
        if opponent:
            point = local(nearest(encounter, area))
            text += [f'encounter_id = &"{opponent}"', 'encounter_position = '+vector(point), 'encounter_radius = 95.0']
        for layer, data, hidden in [("Ground", {p:t for p,t in cells.items() if area_for(p[0]*CELL)[0] == name}, False),
                                    ("Limits", {p:(6,4) for p in guards if area_for(p[0]*CELL)[0] == name}, True)]:
            blob = b"\0\0" + b"".join(struct.pack("<hhHHHH", p[0]-start//CELL, p[1]-36, 0, tile[0], tile[1], transforms.get(p, 0) if not hidden else 0) for p,tile in sorted(data.items()))
            text += [f'[node name="{layer}" type="TileMapLayer" parent="."]', 'z_index = -10',
                     'tile_set = ExtResource("tiles")', f'tile_map_data = PackedByteArray("{base64.b64encode(blob).decode()}")']
            if hidden:
                text.append('visible = false')
        text += ['[node name="Arrival" type="Marker2D" parent="."]', 'position = '+vector(local(arrivals[name]))]
        if name == "Cave":
            text += ['[node name="WaterEdge" type="Marker2D" parent="."]', 'position = '+vector(local(nearest(stitched_position((1625, 3875)), area)))]
        if name == "Forest":
            scar = nearest(stitched_position((10075, 3075)), area)
            arrivals["Scar"] = scar
            text += ['[node name="ScarArrival" type="Marker2D" parent="."]', 'position = '+vector(local(scar))]
        if opponent:
            text += ['[node name="Encounter" type="Marker2D" parent="."]', 'position = '+vector(point),
                     '[node name="Challenger" type="AnimatedSprite2D" parent="."]', 'position = '+vector((point[0],point[1]-40)),
                     'sprite_frames = ExtResource("challenger")', 'animation = &"idle"', 'autoplay = "idle"']
        if name == "Village":
            ker = nearest(stitched_position((9275, 2525)), area)
            text += ['[node name="Ker" parent="." instance=ExtResource("ker")]', 'position = '+vector(local(ker)),
                     '[node name="Sprite" parent="Ker" index="0"]', 'sprite_frames = ExtResource("ker_frames")']
        for i, prop in enumerate(selected):
            text += [f'[node name="{prop["name"]}" type="Node2D" parent="."]', 'position = '+vector(local(prop["anchor"])),
                     f'[node name="Sprite" type="Sprite2D" parent="{prop["name"]}"]',
                     'position = '+vector((prop["position"][0]-prop["anchor"][0], prop["position"][1]-prop["anchor"][1])),
                     'scale = '+vector(prop["scale"]), f'texture = ExtResource("{prop["texture"]}")']
            if prop["rotation"]:
                text.append(f'rotation = {prop["rotation"]:.8f}')
            if prop["flip"]:
                text.append('flip_h = true')
            if outdoor and prop["texture"].startswith(("2_", "3_", "4_", "8_", "9_")):
                text += ['script = ExtResource("wind")', 'material = ExtResource("wind_material")']
            rect = prop["blocker"]
            centre = (rect[0]+rect[2]/2-prop["anchor"][0], rect[1]+rect[3]/2-prop["anchor"][1])
            text += [f'[node name="Body" type="StaticBody2D" parent="{prop["name"]}"]',
                     f'[node name="Collision" type="CollisionShape2D" parent="{prop["name"]}/Body"]',
                     'position = '+vector(centre), f'shape = SubResource("shape_{i}")']
        text += [f'[node name="{"Leaves" if outdoor else "Motes"}" type="Node2D" parent="."]', 'z_index = 8',
                 'script = ExtResource("particles")', f'region = Rect2(0, 0, {end-start}, 3300)', f'amount = {46 if outdoor else 28}']
        if outdoor:
            text += ['material = ExtResource("leaf_material")', 'textures = Array[Texture2D]([ExtResource("leaf1"), ExtResource("leaf2")])',
                     'shadow_textures = Array[Texture2D]([ExtResource("shadow1"), ExtResource("shadow2")])', 'particle_scale = 0.6']
        if name == "Village":
            text += ['[editable path="Ker"]']
        write(f"scenes/world/connected/{name.lower()}.tscn", "\n".join(text)+"\n")

    world = ['[gd_scene format=3]', '[ext_resource type="Script" path="res://scripts/environments/continuous_world.gd" id="world"]']
    for area in AREAS:
        world += [f'[ext_resource type="PackedScene" path="res://scenes/world/connected/{area[0].lower()}.tscn" id="{area[0]}"]']
    visual_left = min(min(x * CELL for x,y in cells), min(p["bounds"][0] for p in props))
    visual_top = min(min(y * CELL for x,y in cells), min(p["bounds"][1] for p in props))
    visual_right = max(max((x+1) * CELL for x,y in cells), max(p["bounds"][0]+p["bounds"][2] for p in props))
    visual_bottom = max(max((y+1) * CELL for x,y in cells), max(p["bounds"][1]+p["bounds"][3] for p in props))
    camera_rect = (math.floor(visual_left-200), math.floor(visual_top-200),
                   math.ceil(visual_right+200)-math.floor(visual_left-200), math.ceil(visual_bottom+200)-math.floor(visual_top-200))
    world += ['[node name="ConnectedWorld" type="Node2D"]', 'y_sort_enabled = true', 'script = ExtResource("world")',
              'camera_bounds = Rect2('+', '.join(map(str, camera_rect))+')',
              '[node name="Backdrop" type="Polygon2D" parent="."]', 'z_index = -30', 'color = Color(0.045, 0.04, 0.05, 1)',
              'polygon = PackedVector2Array(1000, 1400, 13400, 1400, 13400, 5500, 1000, 5500)']
    for area in AREAS:
        world += [f'[node name="{area[0]}" parent="." instance=ExtResource("{area[0]}")]', 'position = '+vector((area[1],1800))]
    write("scenes/world/connected_world.tscn", "\n\n".join(world)+"\n")
    demo = (ROOT / "scenes/demo.tscn").read_text(encoding="utf-8")
    demo = re.sub(r'load_steps=\d+ ', '', demo)
    demo = re.sub(r'\[ext_resource type="PackedScene" path="res://scenes/world/[^\n]+\n', '', demo)
    demo = re.sub(r'\[ext_resource[^\n]*id="(?:ker|ker_frames)"\]\n', '', demo)
    demo = demo.replace('[node name="ScarDemo"', '[node name="ConnectedDemo"')
    demo = demo.replace('[sub_resource type="Resource" id="scar_line"]', '[ext_resource type="PackedScene" path="res://scenes/world/connected_world.tscn" id="world"]\n\n[sub_resource type="Resource" id="scar_line"]')
    demo = demo.replace('script = ExtResource("1")\n', 'script = ExtResource("1")\nconnected_world = true\n', 1)
    start = demo.index('[node name="Exploration"')
    end = demo.index('[node name="Scar"', start)
    demo = demo[:start]+'[node name="Exploration" parent="." instance=ExtResource("world")]\n\n'+demo[end:]
    for marker, point in [("VillageStart",arrivals["Village"]), ("ForestStart",arrivals["Forest"]), ("VillageReturn",arrivals["Village"]), ("Scar",arrivals["Scar"]), ("Arthur",arrivals["Village"])]:
        demo = re.sub(r'(\[node name="'+marker+r'"[^\n]*\]\n)position = Vector2\([^\n]+\)', lambda m:m[1]+'position = '+vector(point), demo)
    demo = demo.replace('scale = Vector2(1.4, 1.4)', 'scale = Vector2(1, 1)')
    demo = demo.replace('movement_bounds = Rect2(70, 685, 1140, 55)',
                        f'movement_bounds = Rect2({visual_left}, {visual_top}, {visual_right-visual_left}, {visual_bottom-visual_top})')
    demo = demo.replace('[editable path="Exploration/Village/Ker"]', '')
    write("scenes/connected_demo.tscn", demo)
    print("Area arrivals:", arrivals)
    print("Generated seven individual area scenes, connected_world.tscn, connected_demo.tscn and the shared collision TileSet.")


if __name__ == "__main__":
    build()
