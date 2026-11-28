"""Authoring regression checks against the untouched PR #2 reference scene."""
from pathlib import Path
import base64
import re
import struct
import unittest

ROOT = Path(__file__).resolve().parents[2]
REFERENCE = ROOT / "scenes/level_design.tscn"


def vector(text, property_name, default=(0.0, 0.0)):
    match = re.search(r"^" + property_name + r" = Vector2\(([^,]+), ([^)]+)\)", text, re.M)
    return tuple(map(float, match.groups())) if match else default


def nodes(text):
    return [(match[1], match[2], match[3]) for match in re.finditer(
        r'\[node name="([^"]+)"([^\n]*)\]\n([^\[]*)', text)]


def tile_cells(text, origin=(0, 0)):
    data = base64.b64decode(re.search(r'tile_map_data = PackedByteArray\("([^"]+)"\)', text)[1])
    cells = {}
    for offset in range(2, len(data), 12):
        x, y, source, ax, ay, transform = struct.unpack_from("<hhHHHH", data, offset)
        cells[x + origin[0], y + origin[1]] = (source, ax, ay, transform)
    return cells


def expected_position(point):
    """Independent specification of the approved composed mockup transform."""
    x, y = point
    column, row = int(x // 50), int(y // 50)
    if column >= 165:
        x -= 50 * sum(gutter < column for gutter in (175, 186, 197, 208, 227))
        y -= 50 * sum(gutter < row for gutter in (47, 55, 63)) if column < 209 else 100
    column, row = int(x // 50), int(y // 50)
    return (x - 50 * sum(gutter < column for gutter in (65, 76, 87, 98, 109, 120, 131, 142, 153, 164)),
            y - (200 if column < 66 else 50 * sum(gutter < row for gutter in (47, 55, 63, 71, 79, 87, 95)) if column < 165 else 100))


def expected_cell(cell):
    x, y = cell
    if x >= 165 and (x in (175, 186, 197, 208, 227) or x < 209 and y in (47, 55, 63)):
        return None
    # Outdoor compaction never changes a cave column or row.
    if x in (65, 76, 87, 98, 109, 120, 131, 142, 153, 164) or 66 <= x < 165 and y in (47, 55, 63, 71, 79, 87, 95):
        return None
    shifted = expected_position((x * 50, y * 50))
    return int(shifted[0] / 50), int(shifted[1] / 50)


class ConnectedLayoutTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.reference = REFERENCE.read_text(encoding="utf-8")
        cls.world = (ROOT / "scenes/world/connected_world.tscn").read_text(encoding="utf-8")
        cls.areas = []
        for name, header, body in nodes(cls.world):
            if 'instance=ExtResource(' in header:
                path = ROOT / ("scenes/world/connected/" + name.lower() + ".tscn")
                cls.areas.append((name, vector(body, "position"), path.read_text(encoding="utf-8")))

    def test_seven_separate_native_scenes(self):
        self.assertEqual({name for name, _, _ in self.areas},
                         {"Village", "Forest", "Cave", "Cavern", "Depths", "WheatMaze", "WheatField"})
        for name, origin, scene in self.areas:
            self.assertEqual(origin[0] % 50, 0, name)
            self.assertEqual(origin[1] % 50, 0, name)
            self.assertIn('[node name="Ground" type="TileMapLayer"', scene)
            self.assertIn('[node name="Limits" type="TileMapLayer"', scene)

    def test_village_chunk_edges_are_stitched_without_internal_void_strips(self):
        actual = {}
        for _, origin, scene in self.areas:
            actual.update(tile_cells(scene, (int(origin[0] / 50), int(origin[1] / 50))))
        # Four 10x7 chunks per middle row; the bottom row has three chunks.
        # The editor's one-cell spacer rows/columns must not survive in-game.
        for left, top, width, height in [(155, 45, 40, 14), (165, 59, 30, 7)]:
            for y in range(top, top + height):
                for x in range(left, left + width):
                    tile = actual.get((x, y))
                    self.assertIsNotNone(tile, f"An empty layout gutter remains at village tile {(x, y)}")
                    self.assertNotEqual(tile[1:3], (6, 4), f"A black layout gutter remains at village tile {(x, y)}")

    def test_only_layout_gutters_and_cave_door_cells_change(self):
        original = tile_cells(self.reference)
        expected = {}
        trimmed = 0
        for cell, value in original.items():
            shifted = expected_cell(cell)
            if shifted is None:
                self.assertIn(value, [(0, 4, 2, 0), (0, 6, 4, 0)], "Only black/leaf layout filler may be trimmed")
                trimmed += 1
            else:
                self.assertNotIn(shifted, expected, "Stitching must not overlap terrain cells")
                expected[shifted] = value
        self.assertEqual(trimmed, 756)
        actual = {}
        for _, origin, scene in self.areas:
            actual.update(tile_cells(scene, (int(origin[0] / 50), int(origin[1] / 50))))
        self.assertTrue(expected.keys() <= actual.keys())
        changed = [cell for cell in expected if actual[cell] != expected[cell]]
        self.assertLessEqual(len(changed) + len(actual.keys() - expected.keys()), 40)
        for cell in changed:
            self.assertEqual(expected[cell][1:3], (6, 4), cell)

    def test_all_rotated_and_flipped_ground_tiles_are_preserved(self):
        original = tile_cells(self.reference)
        actual = {}
        for _, origin, scene in self.areas:
            actual.update(tile_cells(scene, (int(origin[0] / 50), int(origin[1] / 50))))
        self.assertEqual(sum(bool(value[3]) for value in original.values()), 64)
        for cell, value in original.items():
            if value[3]:
                self.assertEqual(actual[expected_cell(cell)], value, cell)

    def test_cave_terrain_and_hazards_translate_without_getting_filled(self):
        original = tile_cells(self.reference)
        actual = {}
        for _, origin, scene in self.areas:
            actual.update(tile_cells(scene, (int(origin[0] / 50), int(origin[1] / 50))))
        for cell, value in original.items():
            if cell[0] < 165 and value[1:3] != (6, 4):
                self.assertEqual(actual[expected_cell(cell)], value, cell)

    def test_cave_chamber_edges_meet_without_editor_gutters(self):
        original = tile_cells(self.reference)
        actual = {}
        for _, origin, scene in self.areas:
            actual.update(tile_cells(scene, (int(origin[0] / 50), int(origin[1] / 50))))
        contacts = 0
        for x, y in original:
            for dx, dy in [(1, 0), (0, 1)]:
                middle, end = (x + dx, y + dy), (x + dx * 2, y + dy * 2)
                if not 66 <= x < 163 or expected_cell((x, y)) is None or expected_cell(middle) is not None or end not in original or expected_cell(end) is None:
                    continue
                if original[x, y][1:3] == (6, 4) or original[end][1:3] == (6, 4):
                    continue
                a, b = expected_cell((x, y)), expected_cell(end)
                self.assertEqual(abs(a[0] - b[0]) + abs(a[1] - b[1]), 1)
                self.assertIn(a, actual)
                self.assertIn(b, actual)
                contacts += 1
        self.assertGreater(contacts, 100)

    def test_all_source_sprite_transforms_including_eight_rotations(self):
        actual = {}
        for _, origin, scene in self.areas:
            area_nodes = nodes(scene)
            roots = {name: vector(body, "position") for name, header, body in area_nodes if 'parent="."' in header}
            for _, header, body in area_nodes:
                if 'type="Sprite2D"' not in header:
                    continue
                parent = re.search(r'parent="([^"]+)"', header)[1]
                relative = vector(body, "position")
                position = tuple(origin[i] + roots[parent][i] + relative[i] for i in range(2))
                actual[parent] = (position, body, relative)
        count, rotated = 0, 0
        for name, header, body in nodes(self.reference):
            if 'type="Sprite2D"' not in header:
                continue
            parent = re.search(r'parent="([^"]+)"', header)[1]
            key = re.sub(r"[^A-Za-z0-9_]", "", parent) + "_" + name
            self.assertIn(key, actual)
            position, generated, relative = actual[key]
            source_position = vector(body, "position")
            # Each sprite/footprint translates rigidly with its source chunk;
            # its local offset, rotation and scale are never squeezed to fit.
            source_anchor = tuple(source_position[i] - relative[i] for i in range(2))
            target_anchor = expected_position(source_anchor)
            expected = tuple(target_anchor[i] + relative[i] for i in range(2))
            for a, b in zip(position, expected):
                self.assertAlmostEqual(a, b, places=5, msg=key)
            for a, b in zip(vector(generated, "scale", (1, 1)), vector(body, "scale", (1, 1))):
                self.assertAlmostEqual(a, b, places=7, msg=key)
            expected_rotation = re.search(r'^rotation = ([^\n]+)', body, re.M)
            rotation = re.search(r'^rotation = ([^\n]+)', generated, re.M)
            self.assertAlmostEqual(float(rotation[1]) if rotation else 0,
                                   float(expected_rotation[1]) if expected_rotation else 0, places=7, msg=key)
            self.assertEqual('flip_h = true' in body, 'flip_h = true' in generated, key)
            self.assertEqual(re.search(r'texture = ExtResource\("([^"]+)"\)', body)[1],
                             re.search(r'texture = ExtResource\("([^"]+)"\)', generated)[1], key)
            count += 1
            rotated += expected_rotation is not None
        self.assertEqual(count, 394)
        self.assertEqual(rotated, 8)

    def test_unmodified_reference_is_not_part_of_the_runtime_export(self):
        config = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        exclusions = re.search(r'^exclude_filter="([^"]+)"', config, re.M)[1].split(",")
        self.assertIn("scenes/level_design.tscn", exclusions)


if __name__ == "__main__":
    unittest.main()
