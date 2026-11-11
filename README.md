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

This is a playable prototype, not the complete chapter. Shops, inventory,
Raze/Ker battles and save-to-disk persistence are not implemented.

The latest HTML5 ZIP is kept locally in `builds/`, not uploaded to GitHub.
See [build notes](docs/builds/itch-html5.md) for details and verification limits.

[Credits](CREDITS.md) · [Tasks](TODO.md) · [Tests](tests/README.md) ·
[Godot authoring guide](docs/combat-authoring.md)
