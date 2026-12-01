# Godot tests

## Current verification · December 1 START outline and character collision

START's default focus rectangle is removed without losing keyboard activation or
the 0.9×–1.1× breathing artwork. Ker, Scar, Haze and Thrantis now have authored
ground-level bodies. The new `test_character_boundaries.gd` first reproduced all
five failures, then passed actual running/hopping approaches from all four sides,
hidden/presentation-only body handling and production collision/navigation/E battles.
Older room-flow tests walk around Ker/Scar rather than through their feet.

**34/35 Godot suites**, **7/7 native rendered checks**, and **21/25 Python checks**
pass. Only the previously documented navigation assertion and four old Python
snapshot/catalogue failures remain. Native teardown warnings stay in the logs.
QA, before/after logs and screenshots: `builds/qa-character-boundaries-2026-12-01/`.
No release archive was rebuilt.

## Earlier verification · December 1 combat bindings

Combat now uses **J/K spells, held L fire, Space/R shuffle**, with WASD/arrows
and Esc unchanged. Exploration bindings are byte-identical to the prior input
map. Physical-key regressions cover the actual left/right card, retired Q/C/X,
held-Space single shuffle, and keyboard Resume without a jump or shuffle leak.
The cards, combat footer and pre-fight control hints use the same new keys.

**33/34 Godot suites** and **4/4 rendered checks** pass; only the inherited
navigation-component assertion remains. Native checks cover combat HUD/tooltips,
the realtime fight, menu resume and the breathing START screen. Accelerated
resource-at-exit warnings remain recorded in the logs. QA/screenshots:
`builds/qa-combat-bindings-2026-12-01/`. No new export was built.

## Earlier verification · December 1 audio and safe puddles

**33/34 Godot suites** and **7/7 native rendered suites** pass. The new
`tests/audio/test_audio_update.gd` covers all 24 imports, duration/looping,
distinct title/in-game-menu music, biome audio, speaker blips, real launch/impact
timing, music-only mute, pause/resume and cleanup. Rendered checks also exercise
safe puddle entry/interior/exit, GPU contact masks, marked enemies, menu resume,
boat opening and the Depths/Village doorway. Puddle death/Retry is removed from
production; the renamed interaction suite replaces the old death expectations.
All four new Python audio-provenance checks pass; combined Python results are
**21/25**, retaining the same three layout snapshots and stale catalogue hash
failure described below. The remaining Godot failure is the same inherited
navigation-component assertion. No accepted layout or artwork was reverted.

QA: `builds/qa-audio-update-2026-12-01/` and
`builds/qa-safe-puddles-2026-12-01/`. Some fast native fixture runs still report
ObjectDB/resource-at-exit warnings; their log entries are retained rather than
treated as proof of perfect resource teardown. These are source/native routing checks,
not a new exported release or human listening approval of the mix. See
[audio routing](../docs/audio-update.md) for reserved assets and encoding.

## Earlier verification · December 1, marked PR #4 rooms

**32/33 Godot suites** and **5/5 native rendered suites** pass, including all three
scene-authored placements, Haze visibility, menu resume, camera transitions and
the Depths/Village collision regression. The remaining Godot failure is the inherited
navigation-component assertion. An isolated untouched PR #4 baseline was captured
before editing: 30/32 suites passed, with that assertion and the old Haze marker
desynchronization; the actor-bound placement removes the latter.

Local Python checks pass **17/21**: the three old layout snapshots and one stale
catalogue asset-hash expectation also fail in untouched PR #4 when supplied with
the same generated catalogue. PR #4 intentionally replaced the village PNGs;
their accepted bytes are preserved, not reverted to satisfy the old catalogue.
The catalogue-free baseline records eight passes, three failures and ten skips.

QA/captures: `builds/qa-marked-enemies-2026-12-01/`. All seven Ground payloads,
existing props, fences, assets and credits match merged PR #4. The only boundary
edit removes 13 stale invisible `Village/Limits` row-30 cells blocking the newly
painted southern clearing. No new release archive was requested or built.

## Earlier checks and running the suites

The local animation catalogue has separate Python checks after regeneration:
`python -m unittest discover -s tests/tools -p test_animation_catalog.py`.
These cover source-byte preservation, complete clip coverage, attribution, frame
bounds, static/reference classification and the self-contained offline HTML file.
See [`tools/animation_catalog/README.md`](../tools/animation_catalog/README.md).

Connected-layout authoring checks run with
`python -m unittest discover -s tests/tools -p test_connected_layout.py`.
Eight checks compare the seven area instances against the untouched PR #2 layout:
village and cave chunk edges have no editor gutters; only declared spacers, 53 plain
leaf-filler cells, 703 black spacer cells and remaining door/bridge cells change;
cave/water/pit terrain translates intact; all 64 transformed terrain tiles and 394 source props retain their
artwork, scale, rotation and flip while translating with their chunks. The original
reference scene stays out of the runtime export. The build pipeline runs these
against its isolated source snapshot. `test_combat_delivery.py` adds three checks
for all 26 new PNG hashes, effect ordering/nonlooping clips and CavePave branding.
All three Python suites together contain 21 tests; ten catalogue-only tests skip
inside the isolated snapshot, where the generated catalogue is intentionally absent.

The boat/VN opening verification on November 30 passed **28/29 Godot suites**
and **18/21 Python checks**. The remaining failures match the accepted PR #3
baseline: `test_connected_world` finds one isolated navigation cell, and the
`test_all_source_sprite_transforms_including_eight_rotations`,
`test_cave_terrain_and_hazards_translate_without_getting_filled` and
`test_only_layout_gutters_and_cave_door_cells_change` snapshots predate its
authored level edits. Do not regenerate the scenes to erase those edits.
Six native rendered suites passed, including the boat opening, menu resume,
camera edges, puddle death, main screen and dialogue occlusion. Logs/captures are
under `builds/qa-boat-dialogue-2026-11-30/`; no new release ZIP was built.

The subsequent camera-transition revision passed **29/30 Godot suites**, all
**four native rendered checks** (transitions, boat opening, maze framing and menu
resume), and **18/21 Python checks**, with only the same accepted PR #3 failures.
The old grove framing jump measured about 150 world pixels in one frame; the
bidirectional transition regression now measures under 4.4 with no zoom changes.
Logs/captures: `builds/qa-camera-transitions-2026-11-30/`. The portrait presentation,
authored scenes, artwork, dialogue resources and credits are unchanged.

The subsequent single-Haze grove placement passed **30/31 Godot suites** and its
native rendered check, with **4033/4033** reference sprite pixels visible from the
arrival path. Python checks remain **18/21**, with only the same accepted PR #3
failures. All seven TileMap payloads, artwork and dialogue resources are unchanged.
Logs/capture: `builds/qa-haze-grove-2026-11-30/`.

Haze's current production placement is Wheat Maze, replacing the earlier grove
position. `test_haze_placement` checks its actual maze approach, full sprite
visibility, unique encounter trigger and dialogue/battle/return. The release
builder also runs the boat, camera-transition, Haze-placement and menu-resume
suites against exported PCK resources.

Release builds remain strict by default. `tools/build_playable_demo.py
--allow-pr3-baseline` explicitly records only the known navigation assertion and
the exact three PR #3 snapshot failures instead of counting them as passes.
Unexpected failures, import/export errors and timeouts still block packaging.

The November 30 maze build passed **30/31** isolated Godot suites and **12/13**
native exported-PCK rendered suites; the known PR #3 graph assertion is reported
separately in both. The current Haze sprite visibility is **4030/4034** reference
pixels. Local Python checks remain **18/21**, with the same three PR #3 snapshot
failures. See `builds/CavePave-2026-11-30-html5-qa/` and
`builds/qa-haze-maze-2026-11-30/`; [build notes](../docs/builds/itch-html5.md)
record the archive hash, browser-startup smoke test and verification limits.

The subsequent local doorway-corner fix passes **31/32 Godot suites**, all **six
native rendered checks** (doorway movement, camera transitions, Haze placement,
house bounds, maze framing and puddle death), and **18/21 Python checks**. Only
the same accepted PR #3 failures remain. The formerly stuck off-centre approach
now records zero stopped ticks. Authored scenes/resources/artwork are unchanged.
QA: `builds/qa-depths-village-2026-11-30/`. The local human playtest confirmed that
the sticking is gone; the visual framing mockup remains unapplied.
The v2 archive also passes **31/32 source Godot suites** and **13/14 native
exported-PCK rendered suites**, including the doorway regression. Only the same
accepted PR #3 graph/snapshot failures are recorded separately. Build QA:
`builds/CavePave-2026-11-30-html5-v2-qa/`.

Use **Godot 4.7.2 stable**. Import first:

```sh
godot --headless --editor --path . --import
```

Run each scene suite with `godot --headless --path . --script res://<path>`:

| Suite | Public behavior |
| --- | --- |
| `tests/world/test_character_boundaries.gd` | No START focus rectangle; real Ker/Scar/Haze/Thrantis collisions from all sides while running/hopping, hidden/view-only bodies, production navigation and reachable E encounters |
| `tests/audio/test_audio_update.gd` | Updated audio imports, looping, music ownership, biome/speaker routes, real combat launch/impact timing, mute, pause and bounded teardown |
| `tests/world/test_main_screen.gd` | Project startup, native main/credits/back controls, exact five-person ordered roster/roles, imported source/license links, scroll/focus/music/mute, keyboard Play into actual Ker, duplicate guard/config diagnostics and native Quit |
| `tests/world/test_boat_opening.gd` | Production START beside the actual boat with one Ker on safe shore, walk-away/return route, unchanged eleven-page verse, large bottom-anchored portraits, foreground-box occlusion, all supplied expression families/fallbacks, speaker highlighting, narration/completion cleanup and bounded camera pan/restore/pause |
| `tests/world/test_camera_transitions.gd` | Actual run input across all six joins in both directions and the former grove framing discontinuity; visible-camera displacement/constant scale, dialogue speaker/narration/return easing and menu freeze |
| `tests/world/test_depths_village_join.gd` | Actual two-way approach and held walk/run across all shared doorway rows and off-centre edge cases; zero stuck ticks, no teleports, preserved source boundary collision and solid walls outside the opening |
| `tests/world/test_haze_placement.gd` | One scene-authored Haze at the marked far end of the long wheat room, actor-bound interaction position, safe actual-input approach, correct portrait/area-biome battle/return, and rendered visibility compared with an unoccluded reference |
| `tests/world/test_marked_enemy_placements.gd` | All three marked PR #4 placements as standalone editable area-scene instances; unique actors, triggers following dragged nodes, safe movement from area arrivals, rendered screenshots and correct Scar/Haze/Thrantis battle returns |
| `tests/world/test_menu_resume.gd` | Actual full-game Escape menu/credits/Resume in dialogue, exploration and combat; frozen state/audio, same instance, two-way mute, no Space-jump/shuffle or held D/L leak |
| `tests/world/test_connected_world.gd` | Actual START into seven individually instanced areas; real-input round trip without teleports or E gates, area music, house/void recovery, Scar/Haze/Thrantis combat returns, menu/shader pause; rendered mode checks Arthur's visible pixels in each area |
| `tests/world/test_maze_camera.gd` | All wheat wall upper/middle/lower footprints, four native run/hop collision approaches, and constant-scale whole-world camera framing at shoreline/maze/field edges without per-scene clamps |
| `tests/world/test_puddle_interaction.gd` | Actual safe puddle entry/exit without death or Retry, player-following shader, hop/landing contact, pause/resume and unchanged deep-water blocking |
| `tests/world/test_water_shaders.gd` | Distinct puddle/coast programs, world-cell puddle rim mask, independent clocks and menu/battle freeze; GPU checks animation, player-contact locality/removal, edge-specific treatment and unchanged dry terrain/alpha |
| `tests/combat/test_artist_combat_update.gd` | Six taser frames/anchor/cue, actual weapon and spell input, five artist effect triggers, rendered visibility and no duplicate procedural slash, pause, completion/cap/Retry cleanup and unchanged shot timing |
| `tests/characters/test_animation_imports.gd` | Arthur/Haze/Ker frames, order, transparency, loops |
| `tests/characters/test_arthur_controller.gd` | Existing exploration input/movement/animation lifecycle |
| `tests/characters/test_demo_assets.gd` | Original ranged frame count, current taser/Scar playback and firing cues |
| `tests/combat/test_realtime_arena.gd` | Split-territory boundaries, immediate direction interruption/held fallback, physical WASD/J/K/L, Space/R shuffle, held-Space single activation, retired Q/C/X, forward facing and terrain |
| `tests/combat/test_spell_deck.gd` | Two slots, right-slot compaction, empty-slot keys, costs, regeneration, manual/automatic shuffle |
| `tests/combat/test_spell_effects.gd` | Power/burst scaling, shield loss, explicit shuffle artifact timing, targeted strike, healing cap, reset |
| `tests/combat/test_realtime_encounter.gd` | Locked melee sweep/rain warnings, independent territorial Scar patrol, live shuffle pressure, cardinal splits and terrain damage |
| `tests/combat/test_spatial_spells.gd` | Slash range/row misses and melee clip, locked delayed cross blast and enemy dodge, persistent one-hit trap/root/expiry, pause/freeze, retry/stop cleanup |
| `tests/combat/test_spatial_attacks.gd` | Multi-row travelling waves/dodge, vertical shots, neutral bomb chain and cleanup |
| `tests/combat/test_realtime_lifecycle.gd` | Outcomes/hazard cleanup, retry, input release gating, suspension, simultaneous knockout |
| `tests/combat/test_combat_authoring.gd` | Packed scene sprites/UI, configurable 6×3 encounter, stats, territory/odd-board validation, mana/reload meters and tooltips |
| `tests/combat/test_combat_presentation.gd` | Distinct editable pixel tiles, actual impact/cast/break VFX, pause/charm, animation cleanup, shared cap and invalid configuration |
| `tests/combat/test_boss_balance.gd` | Authored 800-HP Scar / 600-HP Arthur and 60s ideal free-weapon budget |
| `tests/combat/test_realtime_playthrough.gd` | Full production-default victory, retry, defeat via actual running battle |
| `tests/world/test_demo_flow.gd` | Preserved dialogue/music/exploration, bottom pipe-separated controls, full-width center/shared edges/baselines, immediate prompts and rendered touch/floor fit |
| `tests/world/test_ker_opening.gd` | Actual opening uses Ker and the supplied verse minus only the user-removed first-page line; exact approved source, eleven pages, speaker, compact fit and exploration handoff |
| `tests/world/test_realtime_flow.gd` | Actual village/forest → compact realtime fight, held E, physical L/pause, focus, 600-HP retry/return/replay |
| `tests/world/test_cavepave_world.gd` | Actual-movement five-room round trip, shoreline collision, displacement-only footsteps, Haze/Thrantis biome encounters and pause/return/music, offscreen room isolation, updated Arthur clips and all 300 imported hashes |
| `tests/world/test_foliage_shaders.gd` | Independent canopy/leaf shader clocks, menu/room/battle pause and resume, shadows and cave isolation; rendered mode additionally verifies moving canopy pixels, exactly stationary trunks and preserved fade alpha |
| `tests/world/test_dialogue_occlusion.gd` | Both outdoor leaf counts increased to 46; opaque dialogue backing covers the full dock and hides with dialogue; rendered mode compares actual dock pixels with the foreground tree visible versus hidden |
| `tests/world/test_village_house_bounds.gd` | Eleven house-front/side/gap/map-edge approaches, automatic recovery from hidden positions, walking away, run/hop boundaries and valid village spawns; rendered mode verifies Arthur contributes visible pixels |

These replace the turn-rule/preview/action-lock and rejected custom row-Shift
assertions; neither obsolete engine remains as a parallel game mode. Current
contract: [reference combat](../docs/plans/reference-combat.md).
`test_connected_world`, `test_main_screen` and `test_menu_resume` exercise the
production connected world. The direct `scenes/demo.tscn` suites retain the earlier
room-flow, shader, dialogue and house-fix fixtures used by battle scenery.
Tests operate through approved scenes/resources, input, snapshots/signals, and
actual flow, with graph/material inspection for geometry and shader invariants.

For faster deterministic headless runs, add `--fixed-fps 60`. This advances real
engine physics/timers without wall-clock waits; it is not a timing/audio playtest.
The accelerated world suites can emit known audio cleanup/ObjectDB warnings at
process exit; inspect logs even when the exit status is zero.

## Rendered checks

Omit `--headless` and pass a capture directory after `--`:

```sh
godot --path . --script res://tests/combat/test_realtime_playthrough.gd -- captures/combat
godot --path . --script res://tests/world/test_demo_flow.gd -- captures/world
godot --path . --script res://tests/world/test_realtime_flow.gd -- captures/flow
godot --path . --fixed-fps 60 --script res://tests/world/test_village_house_bounds.gd -- captures/houses
godot --path . --fixed-fps 60 --script res://tests/world/test_connected_world.gd -- captures/connected-world
godot --path . --fixed-fps 60 --script res://tests/world/test_camera_transitions.gd -- captures/camera-transitions
```

The production-default test uses scripted controls and records simulated fight
duration. It checks a reproducible winnable route, not human reaction difficulty.
Its unattended driver explicitly chooses Resume if desktop automation steals OS
focus; the separate encounter-flow suite tests actual suspension and input gating.
Rendered captures support layout/visibility judgments, not final animation/audio
quality. Native focus notification tests complement, not replace, actual exported
browser focus/input checks. See [HTML5 checks](../docs/builds/itch-html5.md).

Pass `-- --weapon-only` for a no-spell/no-shuffle route, or `-- --spells-only` for
zero basic weapon shots. A capture directory may precede either flag. The default
driver deliberately positions for each spell, only tapping the weapon during reload.
The spell-only assertion verifies the actual weapon-shot counter is zero, and the
full-kit journey checks actual use of slash, blast and trap cards.
Attack-variety headless measurements: mixed kit **22.63s, 24 casts, four shuffles,
600 HP**; spells only **20.23s, 24 casts, four shuffles, 600 HP**; weapon only
**107.32s, zero casts/shuffles, 420 HP**. Hands are randomized; these are observed
scripted runs, not a deterministic timing guarantee or human balance test.
Final headless recheck: mixed kit **17.07s, 20 casts/three shuffles, eight weapon
shots**; spells only **20.83s, 24 casts/four shuffles, zero weapon shots**.
Normal-speed rendered spells-only route: **16.72s, 21 casts/three shuffles,
600 HP, zero weapon shots**, with full retry and defeat. Close-up rendered
slash/mark/sigil/root checks also pass. The cosmetic cap preserves both pending
blasts; root does not cancel enemy attacks.
The older neutral-board and first split-board recordings are historical, not
current attack-variety verification.
The authoring suite also verifies real viewport pointer targeting for both native
spell tooltips; rendered tooltip capture is available through its capture argument.

Record 30 seconds of the actual production fight with deliberate spell-only
controls (not a human playtest):

```sh
godot --path . --script res://tools/record_combat_preview.gd --write-movie builds/combat-preview.avi --fixed-fps 60 --quit-after 1808 --disable-vsync
```

Movie mode records simulation time at 60 FPS, even if encoding runs slower than
real time. Trim/transcode the output to MP4/GIF with FFmpeg; do not alter combat
stats for the recording. The separate spatial-spell suite accepts a capture
directory for close-up slash, windup, armed trap and rooted Scar screenshots.

Historical 200/800-HP measurements, before the latest control/health/HUD revision:
headless full kit 17.23–18.77s, 21–23 casts, three shuffles, 200 HP remaining;
weapon-only 74.08s headless / 74.03s rendered, zero casts/shuffles, 80 HP remaining. A normal-speed rendered
full-kit final recheck took 17.47s, 22 casts, three shuffles, 200 HP. Production deck order
is randomized; these are observed runs, not guaranteed deterministic timing.
