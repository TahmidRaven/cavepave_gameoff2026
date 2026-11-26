# Cave Pave world and asset authoring

The November 26 artist handoff now drives the title screen and five connected,
editable Godot rooms. The HTML prototypes supply the native terrain layouts;
the artist's video supplies composition and atmosphere references.

## Play the rooms

Start `project.godot` in Godot 4.7.2. Choose START and advance Ker's unchanged
opening with E. Follow the gold exit markers:

**Autumn Village → Fluttering Grove → Lantern Quay → Ember Cavern → Sunken Chamber**.

All exits work in both directions. Move northeast through the grove to find the
cave gate. Scar remains on the lower forest path. Haze appears in the grove,
quay and cavern; Thrantis is in the depths. E near a challenger starts a battle.
Haze and Thrantis currently share Scar's 800-HP mechanical encounter template;
their supplied sprites, entry cards, names and biome presentation are distinct,
not new independently balanced boss AI. Retry/return and same-instance Esc-menu
resume retain the existing combat contract.

## Edit native scenes

- `scenes/world/{village,forest,cave,cavern,depths}.tscn`: paint `Ground` with the
  TileMapLayer tools. Source tiles remain 50×50, displayed at 2× scale.
- Room Inspector: bounds, biome, music/ambience, challenger location, and `exits`.
  Each `WorldExit` contains its label, interaction radius, destination and arrival.
- Props use ground-level anchors and foot collisions. Rooms and actors are
  Y-sorted; designated foreground canopies fade when Arthur stands behind them.
- Deep-water shoreline tiles have native TileSet collision polygons. Boat hull,
  trees, houses, well and stalagmites have separate editable footprints.
- The opaque northern village town-wall/house backdrop is inaccessible scenery.
  `TownBoundary` closes all side routes; village movement stays within
  `Rect2(70, 430, 1660, 490)` on the visible street. Arrival and physics-step bounds
  clamping return invalid hidden positions to safe ground, so Arthur can walk away.
- Hidden rooms disable their TileMap and prop collisions and stop processing.
- Camera follow applies to the large rooms; compact chambers use a fixed fit.
- `resources/cavepave/materials/`: canopy wind and falling-leaf ShaderMaterials.
  Tune `wind_pixels`, `canopy_bottom`, `dapple_strength` and `shimmer_strength` in
  the Inspector. The upper foliage sways while trunk/root pixels stay fixed.
  Falling leaves tumble at varied depths with the artist's paired shadow textures.
  Original PNGs are unchanged. Explicit per-instance clocks, rather than global
  shader TIME, freeze during menus, hidden rooms and combat pause. Active battle
  scenery animates independently while covered exploration stops processing.
  Village and grove each use 46 falling leaves (approximately 20% above the
  original 38). The active dialogue dock has a full-width opaque backing, so trees
  and particles cannot show through the panel or its margins. It hides with dialogue.
- `resources/cavepave/biomes/`: battle backdrop, intact/cracked tile presentation,
  tint and battle music. Board rules, enemy attacks and spell resources are unchanged.
- `scenes/ui/title_artwork.tscn`: original layered 640×360 title artwork at 2×,
  with reduced shadow opacity. Source lighting overlay 12 and empty layer 6 are
  intentionally omitted. START and gear use atlas crops of the original menu art;
  native keyboard focus, Credits, Resume, Quit and mute remain available.

The original scenes and animation deliveries remain available for historical
tests. The actual demo overrides Arthur/Ker with the new frame resources.
Haze's differently sized slash clip has its own ground anchor. Talking portraits
use the supplied speaker art; encounter banners are animated character cards,
not spell icons. The giant-orchid ZIP is a layered landscape, not an animation.
Additional imported expressions, enemies, landscapes and shop/menu tracks remain
available to author future content; importing them does not imply new shops or quests.

## Import and rebuild

```sh
python tools/import_cavepave_assets.py V:/Assetst
godot --headless --editor --path . --import
godot --headless --path . --script res://tools/build_cavepave_scenes.gd -- --replace-generated
```

The importer rejects differing existing source assets. Nested ZIP paths are
validated. Music and ambience use quality-5 Vorbis derivatives, while source
files stay untouched. `assets/cavepave/manifest.json` records destination hashes,
source hashes and transformations. `reference_maps.json` contains authored map
data only, without Scratch/TurboWarp JavaScript. Malformed prototype tile IDs
90, 60 and 41 are corrected to 9, 6 and 14 during scene generation.

**Rebuilding overwrites generated scenes/resources and their manual edits.** The
generator refuses an ordinary rerun; use the explicit flag only intentionally.
Saved rooms and resources are runtime assets; shipping does not require Python,
the source drive, the HTML prototypes, or the generator.

## Audio and verification

The title uses `titlescreen.ogg`; village/grove use `firstbiome.ogg` plus biome
ambience; cave rooms use `cave.ogg`; battles use `raze.ogg`. Area audio returns
after combat. Footsteps follow actual grounded displacement, including collision
and jump suppression, rather than menu WASD events. Arena shot/cast/hit signals
trigger the supplied SFX. Menu/pause freezes active audio along with gameplay;
M mutes music and ambience without disabling combat effects.

All 23 headless suites pass. The world suite walks the complete outward and
return route using actual input, verifies water collision and stopped footsteps,
enters shore/cavern/depths encounters, and rehashes every imported file. Rendered
native captures are in `builds/cavepave-captures/`. Accelerated headless teardown
still reports known ObjectDB/resource-in-use warnings; passing suites are not a
claim of universally clean logs or a human audio/balance playtest.

The house-boundary suite checks eleven northern approach routes, automatic
recovery from old hidden positions, walking away, run/hop boundaries and village
spawns. Four rendered suites also pass against the actual exported PCK: main
screen, dialogue occlusion, foliage shaders and house visibility/recovery.
House captures: `builds/CavePave-playable-demo-2026-11-26-html5-v2-qa/captures/test_village_house_bounds/`.

The foliage suite also runs on the actual Compatibility GPU renderer: canopy
pixels change over time, trunk/root pixels are byte-identical, and faded trees
retain their intended alpha. Capture an eight-second native wind preview with:

```sh
godot --path . --fixed-fps 60 --script res://tools/record_foliage_preview.gd -- builds/foliage-preview-frames
```

The local Web build is `builds/CavePave-playable-demo-2026-11-26-html5-v2.zip`.
The recorded wind preview is `builds/CavePave-leaf-shaders.mp4` (also available as GIF).
See [HTML5 build notes](builds/itch-html5.md) for hashes and browser smoke-check scope.
