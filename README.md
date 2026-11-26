# Cave Pave

A Game Off 2026 prototype with an autumn village, forest grove, lantern quay,
two cavern rooms, Ker's opening dialogue, and real-time spell combat.

Combat uses Eden-inspired split 4×4 territories: move forward for a melee cleave,
mark delayed Starfall blasts, or root Scar with a persistent Thorn Sigil trap.
Cycle two spells while mana regenerates; Scar keeps moving and attacking during
shuffle. Space is an optional ranged weapon, not the whole combat loop.

## Play

Open `project.godot` in **Godot 4.7.2 stable** and press **F5**.
Choose the artist's **START** button. Advance Ker's dialogue with **E**, follow
the **Forest** marker, then explore northeast to **Cave**, **Cavern**, and **Depths**.
Press **E** near a gate or challenger. Scar remains on the forest's southern path;
Haze and Thrantis use the current encounter rules with their supplied animations.

Press **Esc** during play to open the menu. **Resume** continues without resetting
progress; **Credits** shows the team and asset sources.

## Controls

| Action | Keys |
| --- | --- |
| Move | WASD / arrows |
| Run / hop in exploration | Shift / Space |
| Interact / advance dialogue | E |
| Cast left / right spell | Q / C |
| Fire weapon | Hold Space |
| Shuffle deck | R; automatic when empty |
| Menu | Esc |
| Mute music | M |

## Project

- `scenes/ui/main_screen.tscn` — main menu and credits
- `scenes/demo.tscn` — exploration and dialogue
- `scenes/combat/battle.tscn` — combat and HUD
- `resources/combat/` — editable stats, spells and attack patterns
- `scenes/world/` — five native tile/prop rooms with editable exits and collisions
- `resources/cavepave/` — updated animations, TileSets and battle biomes
- `assets/cavepave/` — November 26 handoff and source-hash manifest
- `shaders/foliage/` — wind-sway canopies and falling-leaf lighting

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
| Ker's opening text and pagination | `resources/dialogue/ker_opening.tres` |

Use **Make Unique** when a shared Resource should change for only one instance.
Restart the fight after tuning; press **F6** on `battle.tscn` to test combat directly.
See the [combat guide](docs/combat-authoring.md) and
[world and asset guide](docs/cavepave-world.md) for details.

## Status

This is a playable prototype, not the complete chapter. Shops, inventory,
Raze/Ker battles and save-to-disk persistence are not implemented.

The local HTML5 preview is
`builds/CavePave-playable-demo-2026-11-26-html5-v2.zip` (not uploaded or published).
This version fixes Arthur disappearing and getting trapped behind the village houses.
See [build notes](docs/builds/itch-html5.md) for details and verification limits.

[Credits](CREDITS.md) · [Tasks](TODO.md) · [Tests](tests/README.md) ·
[Godot authoring guide](docs/combat-authoring.md)
