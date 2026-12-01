# CavePave

A Game Off 2026 prototype with one connected overworld assembled from separate
village, grove, shoreline, cavern, depths, wheat-maze and field scenes, Ker's
opening dialogue, and real-time spell combat.

Combat uses Eden-inspired split 4×4 territories: move forward for a melee cleave,
mark delayed Starfall blasts, or root Scar with a persistent Thorn Sigil trap.
Cycle two spells while mana regenerates; Scar keeps moving and attacking during
shuffle. L fires an optional ranged weapon, not the whole combat loop.

## Play

Open `project.godot` in **Godot 4.7.2 stable** and press **F5**.
Choose the artist's **START** button. Arthur begins on the shore beside the boat,
with Ker nearby; advance his unchanged introduction with **E**. Large talking
portraits sit behind the text box, with speaker highlighting and authored expressions.
The camera eases toward the speaker, then returns to exploration framing.
Exploration keeps one consistent scale across areas, without scene-edge clamps
or automatic zoom-to-fit changes.
Walk east through the caves to the village, grove, wheat maze and field.
Area joins need no interaction key or teleport. Ker stays at the boat afterwards.
Press **E** near a challenger. Scar is in the maze's upper chamber, Haze is at
the far end of the long wheat room, and Thrantis is in the southern village clearing.
Each is an editable node in its area scene, using the current encounter rules
and supplied animations. Ker and the enemies have solid foot-level collision;
walk around them rather than through them, including while hopping.
Cavern/depths puddles are safe to walk through; grounded contact creates
player-following shader ripples. Deep shoreline water still blocks movement.
Puddles and shoreline water have distinct, pixel-preserving shaders.
Combat includes the new six-frame Arthur taser and artist-drawn impact/slash effects.
The December audio handoff supplies new area/menu music, Scar's battle theme,
forest ambience, biome footsteps, dialogue blips and combat sounds.
See the [audio routing and tuning guide](docs/audio-update.md).

Press **Esc** during play to open the menu. **Resume** continues without resetting
progress; **Credits** shows the team and asset sources.

## Controls

| Action | Keys |
| --- | --- |
| Move | WASD / arrows |
| Run / hop in exploration | Shift / Space |
| Interact / advance dialogue | E |
| Cast left / right spell | J / K |
| Fire weapon | Hold L |
| Shuffle deck | Space or R; automatic when empty |
| Menu | Esc |
| Mute music | M |

## Project

- `scenes/ui/main_screen.tscn` — main menu and credits
- `scenes/connected_demo.tscn` — production exploration and dialogue
- `scenes/ui/dialogue_portraits.tscn` — bottom-anchored VN-style talking artwork
- `scenes/world/connected_world.tscn` — parent world with seven individual area instances
- `scenes/combat/battle.tscn` — combat and HUD
- `resources/combat/` — editable stats, spells and attack patterns
- `scenes/world/connected/` — individually editable connected areas and collisions
- `scenes/level_design.tscn` — preserved, untouched artist layout from PR #2
- `scenes/demo.tscn` / older `scenes/world/` rooms — legacy flow fixtures and battle scenery
- `resources/cavepave/` — updated animations, TileSets and battle biomes
- `assets/cavepave/` — November 26/28 handoffs and source-hash manifests
- `assets/cavepave/audio_update/` — December 1 audio and source/derivative hashes
- `shaders/foliage/` — wind-sway canopies and falling-leaf lighting
- `shaders/puddle_surface.gdshader` — soft mauve puddle rims and slow circular ripples
- `shaders/shoreline_surface.gdshader` — directional coastal waves and pale foam

## Tuning in Godot

For a visual source/usage guide, open `builds/animation-catalog/index.html` in a browser.
It previews the artist clips and coded effects, with source paths and local Use/Skip
choices. See [catalogue tools](tools/animation_catalog/README.md) to regenerate it.

Open `scenes/combat/arena.tscn` and edit its Resources in the Inspector.

| What to tune | Where |
| --- | --- |
| HP, movement speed, weapon damage and fire timing | `resources/combat/arthur_stats.tres` / `scar_stats.tres` |
| Mana, deck, shuffle time and shield loss | `resources/combat/arthur_loadout.tres` |
| Spell costs, effects, damage/healing and projectile speed | `resources/combat/spells/` |
| Scar's attack damage, warning time, cadence and recovery | `resources/combat/scar_*.tres` |
| Board size, split territories, cracked/broken tiles and repair time | `resources/combat/arena_layout.tres` |
| Fighter spawn cells and attack order | `scenes/combat/arena.tscn` |
| Terrain textures and combat effects | `resources/combat/presentation/` / `scenes/combat/effects/` |
| Ker's opening text, pagination and page expressions | `resources/dialogue/ker_opening.tres` |
| Boat start and Ker's opening position | `scenes/world/connected/cave.tscn` (`BoatStart`, `Ker`) |
| Marked enemy positions and interaction bindings | `scenes/world/connected/wheatmaze.tscn` (`Scar`), `scenes/world/connected/wheatfield.tscn` (`Haze`), `scenes/world/connected/village.tscn` (`Thrantis`); area `encounter_actor_path` |

Use **Make Unique** when a shared Resource should change for only one instance.
Restart the fight after tuning; press **F6** on `battle.tscn` to test combat directly.
See the [combat guide](docs/combat-authoring.md) and
[world and asset guide](docs/cavepave-world.md) for details.

## Status

This is a playable prototype, not the complete chapter. Shops, inventory,
Raze/Ker battles and save-to-disk persistence are not implemented.

The latest local HTML5 preview is `builds/CavePave-2026-12-01-html5.zip`.
It includes merged PR #4, the marked enemy placements, updated music/SFX and
dialogue blips, safe puddles with contact ripples, J/K/L combat controls with
Space/R shuffle, breathing START artwork without its focus rectangle, and solid
character footprints. The verified ZIP is local and remains excluded from Git.
The isolated build passed 34/35 source suites and 15/16 native exported-PCK checks;
only the recorded navigation assertion remains. See the build notes below for
the separate accepted Python snapshots and verification limits.

The previous local HTML5 preview is `builds/CavePave-2026-11-30-html5-v2.zip`.
It includes the boat/VN opening, smooth shared-world camera framing and a single
Haze in Wheat Maze, plus the confirmed Depths/Village doorway sticking fix.
The proposed visual framing remains a mockup, not a level change.
Tests retain the explicitly recorded PR #3 baseline failures;
no new regression failures were found. The archive is local, not published.
That archive predates PR #4, the new marked enemy placements and the updated audio; run the current
Godot project for those changes.

An earlier local HTML5 preview is
`builds/CavePave-2026-11-28-html5-v2.zip` (not uploaded or published).
It includes the fully stitched seven-scene world, updated combat animations,
lethal cavern puddles with Retry, animated water, safe collisions and battle returns.
That package fixes full wheat-wall collisions and area-aware camera framing,
removes the duplicate procedural slash, and gives puddles/coast distinct shaders.
It predates merged PR #3 and the boat/VN-dialogue changes in the current project.
See [build notes](docs/builds/itch-html5.md) for details and verification limits.

[Credits](CREDITS.md) · [Tasks](TODO.md) · [Tests](tests/README.md) ·
[Godot authoring guide](docs/combat-authoring.md)
