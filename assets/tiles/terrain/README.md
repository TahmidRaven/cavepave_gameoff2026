# Coastal road tiles

The current artist-supplied set replaces the previous eight-tile version. All 16
PNGs are copied byte-for-byte from Downloads, at **50 x 50 pixels** each. They are
8-bit RGBA images; every alpha value is 255, so all tiles are fully opaque.

## Run the road scene

Press **F5** to run `res://scenes/main.tscn`, which instances the road level.
To edit/run the level directly, open `res://scenes/levels/coastal_road.tscn`
and press **F6**. The map camera is `res://scripts/camera/map_camera.gd`.

This is a saved, editable **40 x 22-cell map (2000 x 1100 pixels)**, not a mockup
image or a runtime map generator. Its four `TileMapLayer` nodes contain the sand,
ocean across the top, a horizontal shoreline, and a continuous six-tile-high
(300 px) red-surface road running east/west through the exact middle of the map.
Ocean occupies rows 0-4, shoreline row 5, and road rows 8-13 (center y = 550 px).
The road continues through both side boundaries. Its top/bottom borders use the
supplied top and bottom edge art, with a two-tile sand strip below the shoreline.
The level has no placeholder ground textures or navigation setup. Main instances
the controllable Arthur scene; see `res://assets/character_animations/arthur/README.md`.

- **WASD / arrow keys:** move Arthur in Main; **Shift** runs, **Space** jumps.
- **Middle/right mouse drag:** pan.
- **Mouse wheel:** zoom.
- **F:** return to the map overview.

## TileSet mapping

Use `res://assets/tiles/terrain/terrain_tileset.tres` on a `TileMapLayer`.
Source IDs now match filenames: frame N is source N. Each source has one tile at
atlas coordinate `(0, 0)`, alternative `0`, on a 50 x 50 grid. Use **Nearest**
texture filtering (already set on the road scene).

Shoreline sources 11 and 12 also have alternative `1`, transposed to put water
above sand. The scene uses these alternatives; the original PNGs are unchanged.

| Frame / source ID | Appearance |
| --- | --- |
| 0 | Red terrain fill A |
| 1 | Red terrain fill B |
| 2 | Red terrain right edge; sand right |
| 3 | Red terrain left edge; sand left |
| 4 | Red terrain bottom edge; sand below |
| 5 | Red terrain top edge; sand above |
| 6 | Red terrain bottom-left outer corner |
| 7 | Red terrain bottom-right outer corner |
| 8 | Red terrain top-left outer corner |
| 9 | Red terrain top-right outer corner |
| 10 | Sand fill |
| 11 | Shoreline A; water left, sand right |
| 12 | Shoreline B; water left, sand right |
| 13 | Turquoise water |
| 14 | Slate water |
| 15 | Deep-blue water |

The map uses turquoise water (13), which best matches the supplied shore. Water
14/15 are imported and available in the TileSet as alternatives, not forced into
the map without matching water-color transition art. Shorelines 11/12 are placed
as static alternating variants; they are not assumed to be animation frames.

## Remaining art limits

- Red outer corners are present; inner/concave corners are not supplied.
- Original shorelines face water-left/sand-right; the scene transposes them to
  water-top/sand-bottom. No shoreline turns are supplied.
- This map uses a straight coastline and straight continuous road to respect those
  limits. Automatic terrain painting rules are not configured.
- Texture repetition and some joins remain visible in the original artwork.
  No artist pixels have been edited or fabricated to hide them; only shoreline
  orientation is changed through TileSet alternatives.
