# SHIFT

A Game Off 2026 prototype featuring village and forest exploration, Ker's opening
dialogue, and a real-time grid battle between Arthur and Scar.

## Play

Open `project.godot` in **Godot 4.7.2 stable** and press **F5**.
Choose **Play**, follow the village path right, and press **E** to enter the forest.
Approach Scar and press **E** to start the fight.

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

## Tuning in Godot

Open `scenes/combat/arena.tscn` and edit its Resources in the Inspector.

| What to tune | Where |
| --- | --- |
| HP, movement speed, weapon damage and fire timing | `resources/combat/arthur_stats.tres` / `scar_stats.tres` |
| Mana, deck, shuffle time and shield loss | `resources/combat/arthur_loadout.tres` |
| Spell costs, effects, damage/healing and projectile speed | `resources/combat/spells/` |
| Scar's attack damage, warning time, cadence and recovery | `resources/combat/scar_*.tres` |
| Board size, cracked/broken tiles and repair time | `resources/combat/arena_layout.tres` |
| Fighter spawn cells and attack order | `scenes/combat/arena.tscn` |
| Terrain textures and combat effects | `resources/combat/presentation/` / `scenes/combat/effects/` |
| Ker's opening text and pagination | `resources/dialogue/ker_opening.tres` |

Use **Make Unique** when a shared Resource should change for only one instance.
Restart the fight after tuning; press **F6** on `battle.tscn` to test combat directly.
See the [authoring guide](docs/combat-authoring.md) for details.

## Status

This is a playable prototype, not the complete chapter. Shops, inventory,
Raze/Ker battles and save-to-disk persistence are not implemented.

The latest HTML5 ZIP is kept locally in `builds/`, not uploaded to GitHub.
See [build notes](docs/builds/itch-html5.md) for details and verification limits.

[Credits](CREDITS.md) · [Tasks](TODO.md) · [Tests](tests/README.md) ·
[Godot authoring guide](docs/combat-authoring.md)
