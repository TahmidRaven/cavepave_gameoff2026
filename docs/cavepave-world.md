# CavePave world and asset authoring

The November 26 artist handoff drives the title screen, actors and atmosphere.
The November 27 level design from PR #2 now supplies a continuous overworld made
of **seven separate, editable area scenes**, not a flattened map or one giant
authored scene. The original `scenes/level_design.tscn` and source PNGs are unchanged.

## Play the rooms

Start `project.godot` in Godot 4.7.2. Choose START and advance Ker's unchanged
opening with E. Walk directly between areas; **E is for dialogue/challenges, not
area joins**:

**Lantern Quay ↔ Ember Cavern ↔ Sunken Chambers ↔ Autumn Village ↔ Fluttering Grove ↔ Wheat Maze ↔ Wheat Field**.

Arthur starts on safe shore beside the boat in Lantern Quay, with Ker nearby.
His approved introduction plays there; Ker remains at the boat afterwards.
Walk east through the cave network, village and grove to the wheat areas.
Open joins work in both directions without teleporting or
resetting the camera; rune seals gate the final two connections until their
linked fights finish (see below). The PR #4 marked rooms now own the enemies: Scar in the
upper maze chamber, Haze at the far end of the long wheat room, and Thrantis in
the southern village clearing. Each appears once. E near a challenger starts a battle.
Haze and Thrantis currently share Scar's 800-HP mechanical encounter template;
their supplied sprites, entry cards, names and biome presentation are distinct,
not new independently balanced boss AI. Retry/return and same-instance Esc-menu
resume retain the existing combat contract.

### Rune seals and run progress

Two reusable `scenes/world/rune_gate.tscn` instances in `connected_world.tscn`
implement three seals:

| Connection | Requirement |
| --- | --- |
| Grove → Maze, `(9750, 2900)` | Finish Thrantis's fight |
| Maze → Field, `(10950, 2800)` | Finish Scar's fight |
| Field → Maze, same doorway | After safe entry, return seals until Haze's fight finishes |

Either **victory or defeat** counts. Conversation, combat entry and leaving an
unfinished fight do not. The battle's actual completion signal awards progress
immediately; retries, battle returns, menu and credits do not relock it. Progress
belongs to the current game instance, resets with a new run, and is not saved to disk.
Haze's return seal arms only beyond the doorway's east side, not on Arthur's body.
The village/grove boundary remains open: its many crossings cannot be sealed by
one small gate without adding new fences.

The supplied inactive gate PNG remains visible after the four-frame energy loop
fades out. Physical barriers block walking/running/hopping while locked; opening
updates nearby navigation cells without leaving a cached invisible obstacle.
`tools/import_gate_assets.py` preserves all five original PNG byte streams and
records source hashes in `assets/cavepave/rune_gates/manifest.json`.

The maze's old invisible `Limits` cells overlapped the field's already painted
entrance (including maze-local `(24,19)` and `(24,20)`). At runtime, only black
`Limits` cells over another room's walkable floor and directly adjacent to their
owner's walkable floor are cleared. Ground payloads, artwork, wheat, fences and
ordinary perimeter walls stay authored; source scene resources are not rewritten.
`test_shared_join_limits.gd` verifies that scope; `test_rune_gates.gd` exercises
actual KO outcomes, physical crossings, no bypass/hop, safe resealing and run lifecycle.
Camera/menu/geometry fixtures explicitly seed progression when measuring open routes.

## Continuous world authoring

- `scenes/connected_demo.tscn` reuses the existing dialogue, menu, Arthur controller
  and combat flow. `main_screen.tscn` now starts this scene.
- `scenes/world/connected_world.tscn` instances `connected/{village,forest,cave,
  cavern,depths,wheatmaze,wheatfield}.tscn` at their stitched layout positions.
  Open each area separately to paint its `Ground`, edit prop footprints, or move
  its `Arrival` and `Encounter` markers. Each owns its biome/music/ambience settings.
  Keep area origins snapped to the 50px world grid. The parent world's
  `camera_bounds` provides one loose full-map camera envelope. All seven areas
  use the same `exploration_camera_zoom` (default 1.25) and smooth follow;
  individual Ground rectangles do not clamp the camera or force zoom-to-fit.
  Framing may show neighbouring scenes or backdrop around narrow terrain.
  This deliberately replaces the earlier strict scene-edge framing request:
  changing those limits caused visible snaps even with camera smoothing enabled.
- `scripts/environments/continuous_world.gd` derives safe ground, area lookup,
  recovery and cardinal navigation from the actual TileMapLayer data and prop
  rectangles. Arthur uses physical tile/prop collisions and rejects void/shoreline
  water positions. Invalid positions recover to safe ground rather than getting trapped.
- All area instances stay visible and collidable, including their neighbours.
  Crossing a painted area edge changes audio/encounter context without moving
  Arthur. Identical music/ambience streams are not restarted at outdoor joins.
  Menu and battle suspension freeze the entire exploration hierarchy and shaders;
  battle return retains Arthur's exact position.
- The split preserves all **394 source props**, including eight rotated cave props,
  and all 64 rotated/flipped terrain tiles. Village and cave chunks meet edge-to-edge:
  five outdoor spacer columns, three village spacer rows, ten cave/seam columns
  and seven cave spacer rows are removed. Shoreline shifts up 200px and the
  already-compacted outdoor map up 100px, matching the approved full-map proposal.
  Props, footprints, markers
  and neighbouring scene origins move with their chunks; their scale, rotation
  and artwork are unchanged. Only 53 generic leaf-filler cells and 703 black
  spacer cells are trimmed. Ten minimal doorway cells connect remaining safe
  floor sections without crossing purple pools. Shoreline water, exterior void,
  trunks, wheat, wells and houses have physical collisions. Homes use their full opaque footprint;
  foreground props are ground-anchored, Y-sorted and fade over Arthur.
  Wheat uses full snapped 50×50 wall footprints, not small root colliders: adjacent
  wheat cells form continuous solid maze walls and run/hop cannot pass through.
- `resources/cavepave/tiles/connected.tres` uses the original 50×50 terrain atlas,
  with explicit walkability, puddle and collision settings. It excludes the source scene's
  unused out-of-range atlas entries; the source scene itself is not rewritten.
  Invisible `Limits` tile layers close unpainted outer edges, never area joins.
  The untouched reference scene is excluded from Web exports; it remains in the
  repository for editing and comparison, not as an unused runtime resource.
- Regenerate only deliberately: `python tools/build_connected_world.py --replace-generated`.
  This overwrites the connected scenes and manual edits; an ordinary rerun refuses
  to overwrite them. Importing or playing does not require Python or the generator.

### Boat opening and visual-novel dialogue

The merged PR #3 level edits are kept as authored. Moving the opening adds
`Cave/BoatStart` at local `(425, 1825)` and moves Ker from Village to local
`Cave/Ker (575, 1825)` without regenerating any terrain, props or collisions.
The production scene configures `opening_zone`, `opening_spawn_path` and
`opening_actor_path`; the older `demo.tscn` fixture retains its village opening.

`UI/DialoguePortraits` draws the unchanged supplied talking PNGs above the world
and behind the 200px opaque foreground text box. Arthur is on the left, the current
conversation partner on the right; active speakers are bright, listeners subdued.
Transparent margins are cropped through in-memory AtlasTextures and portraits
share a bottom baseline, including the differently sized Thrantis artwork.
Narration hides the stage and conversation completion clears both portraits.

`DialogueLine.expression` selects a supplied variant with a normal-pose fallback.
`page_expressions` can specify expressions for paginated verse; Ker's introduction
uses normal, surprised and scold poses without changing the approved wording or
eleven-page order. Haze's angry/tired and Thrantis's angry/flattered variants are
registered for authored dialogue; they are not new dialogue lines or story events.

During connected-world dialogue the camera eases partway toward a nearby matching
world actor and accounts for the text-box height. It returns smoothly to Arthur
after dialogue. Menu suspension freezes the pan. The same loose whole-world frame
and exploration scale apply throughout; no per-scene clamps or zoom changes are
introduced by speaker changes. Distant actors cannot pull focus across the map.

The camera transition regression crosses every area join in both directions using
actual run input, plus the former grove framing discontinuity at `(9225, 2725)`.
It measures the visible Camera2D centre and zoom, not only the camera node's target,
and covers dialogue focus, speaker changes, narration, return and menu suspension.

PR #3's accepted navigation-island and three older generated-layout snapshot
failures are tracked separately; this change does not silently regenerate or undo
the authored levels to satisfy those historical expectations.

### Scene-authored enemy placements

The marked PR #4 rooms contain editable character-scene instances:

| Area scene | Enemy node | Local position | World position |
| --- | --- | --- | --- |
| `connected/wheatmaze.tscn` | `Scar` | `(625, 375)` | `(10375, 2275)` |
| `connected/wheatfield.tscn` | `Haze` | `(1125, 1025)` | `(12075, 2825)` |
| `connected/village.tscn` | `Thrantis` | `(775, 1675)` | `(8475, 3575)` |

Open an area in Godot's 2D editor and select the named enemy to move it. The
area's `encounter_actor_path` binds interaction and dialogue camera focus directly
to that node, so dragging the enemy also moves its trigger. There is no second
coordinate to keep in sync. `encounter_id` and `encounter_radius` remain editable
on the area; Scar uses 150px and the others 95px.

`scenes/characters/haze.tscn` and `thrantis.tscn` are reusable, ground-anchored
actors using the existing supplied frames; Scar reuses its existing character
scene. All three exist in their individual area PackedScenes without the game
controller. No enemy is positioned or spawned from hardcoded production coordinates.
The old global Scar, maze Haze and depths Thrantis are removed, not duplicated.
PR #4's terrain, fences, prop collisions and artwork remain as merged.

The old invisible `Village/Limits` border at row 30, columns 11–23, crossed the
new southern clearing's entrance and blocked the approach even in the untouched
PR #4 baseline. Those 13 stale boundary cells are removed to open the already
painted room; all Ground payloads, artwork, fences and other boundary cells are
unchanged.

The older `demo.tscn` fixture retains its historical room-flow encounters and
static `encounter_position` fallback; it is not the production main scene.

### Character footprints

Ker, Scar, Haze and Thrantis now contain a reusable
`scenes/characters/character_footprint.tscn` StaticBody2D at ground level. Its
36×16 rectangle is scaled slightly wider for Scar and the larger Thrantis, not
stretched over their entire sprites. Arthur's ordinary physics movement stops
against these feet while walking, running or hopping. The world navigation and
safe-position checks already collect these authored rectangular shapes, so routes
avoid occupied character ground while E encounters remain reachable from beside it.

The artwork, ground anchors and authored positions are unchanged. Actor views
disable the body while hidden, and `blocks_exploration = false` disables it for
the reused combat view. Older room-flow tests now physically walk around Ker/Scar
instead of relying on passing through them.

### Doorway collision edges

The Depths → Village doorway has a one-tile difference in its upper floor edge.
Approaching near that edge previously caught Arthur's rectangular footprint on
`Village/Ground` while his feet remained on valid floor, even with movement held.
The camera and area-state change were not responsible.

`ContinuousWorld` now creates collision-only alternatives for exposed solid-black
boundary corners beside a shared room opening. A 16px bevel lets native
`move_and_slide` carry Arthur around the lip without teleporting or steering input.
Only the cloned runtime TileSet/cells change: source TileMap payloads, textures,
walkability, props, wheat, water and hazards remain intact. Solid straight boundary
faces outside the doorway still block movement. No camera behavior changes.

`tests/world/test_depths_village_join.gd` exercises normal approaches, every shared
doorway row, off-centre upper/lower edges, both directions and walking/running.
It checks zero stopped ticks, bounded per-frame displacement, unchanged source
collision data and the solid boundary above the opening. The local playtest starts
just west of the formerly sticky upper edge, without changing the production spawn.
The user confirmed that the sticking is gone in that local playtest.

### Safe cavern puddles and player contact

Cavern and Depths purple puddles are now shallow, traversable water, including
small puddles and their formerly nonwalkable purple interiors. They never kill
Arthur, freeze exploration, teleport him or open Retry. Runtime navigation includes
the shallow pool tiles, while deep blue shoreline water and solid boundaries
remain blocked. No authored TileMap data or artwork is repainted.

`ContinuousWorld.is_puddle()` tests actual purple pixels, respecting tile flips
and transposition. Grounded contact sends Arthur's world-space feet position to
the puddle shader, producing small flattened mauve ripple rings. The contact
effect eases in/out, follows walking, fades while airborne and returns on landing.
Only purple water pixels are shaded; dry red rock, alpha and painted pool outlines
are unchanged. The old death popup scene is retained as an unused historical
asset, but production no longer instantiates it or enters a puddle-death mode.

Puddles and shoreline have different shaders, not tinted versions of one effect:

- `shaders/puddle_surface.gdshader`: a subdued dark shoulder/soft mauve inner
  meniscus and sparse, slow circular ripples. A two-world-pixel mask is assembled
  at runtime from the actual edited pool tiles, respecting flips/transposition.
  It samples real neighbouring world cells, avoiding false rims along atlas seams.
  Player contact adds local ripple rings within roughly 50 world pixels of the feet.
- `shaders/shoreline_surface.gdshader`: directional travelling wave bands and pale
  sand-edge foam/backwash. No concentric cavern ripples or purple meniscus.

Neither shader displaces geometry, UVs or collision boundaries. Dry sand/red rock
and alpha remain unchanged. ShaderMaterials live under `resources/cavepave/materials/`;
each world duplicates its TileSet/materials and drives explicit clocks, so menu
and battle suspension freeze water as well. Original PNG bytes stay intact.

### November 28 combat animation update

- `tools/import_combat_update.py` copies all 26 delivered PNGs unchanged and records
  their source paths and SHA-256 hashes in `assets/cavepave/combat_update_manifest.json`.
- Basic fire (L) uses Arthur's six-frame `taser` clip, anchor `(50, 94)` and cue frame
  3. Projectile spells retain the existing `ranged` pose. Damage, shot cadence,
  projectile collision and spell windup remain independent of sprite playback.
- `resources/cavepave/frames/combat_effects.tres`: taze on basic-weapon hits,
  gun poof on projectile-spell casts, sword at Arthur slash impacts, dagger at
  Haze/Scar slash impacts, and mantis at Thrantis slash impacts. Mantis order is
  the unnumbered frame followed by frames 1–3; other effects use ascending numbers.
- Effects share the existing bounded World/Casting layers, pause/freeze behavior,
  completion cleanup and Retry cleanup. Existing third-party sparks/explosions and
  their credits remain for other combat feedback. Unique boss AI is still not added.
- Artist priority: sword/dagger/mantis each play as one ink-centred effect fitted
  to the locked slash region. The old procedural cyan/white slash arc and duplicate
  cast spark behind artist sword/gun-poof clips are removed. The catalogue no longer
  advertises the retired code slash. Grid/windup telegraphs and support/blast cues
  without matching supplied clips remain; this is not a claim of all-artist VFX.

## Legacy room and battle-scenery authoring

The earlier five-room `scenes/demo.tscn` remains a regression fixture, not another
production game mode. Its rooms also supply the unchanged battle backdrops.
The following notes concern those older rooms; their E-operated exits are not
used by the connected overworld.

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

All **28 headless suites pass** from the isolated build snapshot. The production
connected-world suite walks the full seven-area round trip with actual input,
verifies no teleporting, physical house/water collisions, stopped footsteps,
run/hop safety, invalid-position recovery, area music and exact-position returns
from Scar, Haze and Thrantis battles. The older room suite retains the legacy
flow/backdrop checks and rehashes all 300 earlier imported files. Eleven Python
terrain/delivery checks pass from the snapshot; ten catalogue checks skip there
and pass separately after regeneration (21 local Python tests pass in total).
The delivery checks verify all 26 new PNG hashes against the untouched sources.
Known accelerated ObjectDB/resource teardown warnings remain recorded; passing
suites do not imply universally clean logs or a human audio/balance playtest.

The house-boundary suite checks eleven northern approach routes, automatic
recovery from old hidden positions, walking away, run/hop boundaries and village
spawns. **Nine rendered suites pass against the actual exported PCK**: main
screen, legacy dialogue occlusion, foliage shaders, legacy house visibility, and
the production connected-world traversal/collision/visibility checks, puddle death,
artist combat updates, water shaders, and maze walls/camera framing. GPU water
tests verify edge-specific puddle treatment, moving highlights, unchanged dry
sand/rock/alpha and independent clocks; combat checks verify no procedural slash
remains behind the artist effect. Four native run/hop approaches test solid wheat.
Current captures and logs: `builds/CavePave-2026-11-28-html5-v2-qa/`.
Full-level overview: `builds/qa-cavepave-refinement/world-preview/implemented-full-level.png`.
Earlier local Chromium HTTP smoke covers engine/START/Ker/exploration, not a full
WebAssembly combat/puddle/shader playthrough or a hosted-iframe test.

The foliage suite also runs on the actual Compatibility GPU renderer: canopy
pixels change over time, trunk/root pixels are byte-identical, and faded trees
retain their intended alpha. Capture an eight-second native wind preview with:

```sh
godot --path . --fixed-fps 60 --script res://tools/record_foliage_preview.gd -- builds/foliage-preview-frames
```

The local Web build is `builds/CavePave-2026-11-28-html5-v2.zip`.
The recorded wind preview is `builds/CavePave-leaf-shaders.mp4` (also available as GIF).
See [HTML5 build notes](builds/itch-html5.md) for hashes and browser smoke-check scope.
