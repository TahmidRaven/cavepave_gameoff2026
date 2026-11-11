# github_gameooff2026

Use **Godot 4.7.2 stable**. Open `project.godot` and press **F5**, or run
`scenes/demo.tscn` with F6. Follow the village path right, press **E** to enter the
forest, approach Scar, and press **E** again.

## Realtime Arthur versus Scar

The Scar encounter replaces the old turn-based demo: movement, firing, enemy
attacks, and projectiles run concurrently. There is no action confirmation, Wait,
Claim, card deck, or selectable legacy combat engine.

| Context | Controls |
| --- | --- |
| Exploration | WASD/arrows walk, Shift runs, Space hops, E interacts |
| Dialogue | E reveals/advances; touch devices show Continue |
| Combat movement | Hold WASD/arrows for orthogonal friendly-tile steps |
| Fire | Hold J or left mouse; straight shots face the nearest enemy in Arthur's row |
| Row Shift | Q left / E right; current row, shared cooldown |
| Pause | Esc; focus loss also pauses, with explicit Resume |
| Music | M or the music button |
| Results | Retry or return to the forest; a fresh interaction replays Scar |

The **8×4** arena starts as two **4×4** territories. Shift wraps tiles, ownership,
and fighters together; warnings and flying shots stay fixed. Shift never pauses
combat, grants protection, or replaces a shot. Scar alternates locked lane-shot
and two-column-blast warnings. Coaching is brief, skippable, and never locks an
action or freezes the enemy. Retry clears combat state and held transition inputs.

Starting values: Arthur/Scar **20/160 HP**, **2 damage**, movement **0.15s**, fire
**0.30s**, Shift **1.5s**, warning **0.8s**, recovery **1.2s**, projectile speed
**10 cells/s**, post-hit protection **0.4s**. These are playtest defaults, not final
balance. Simultaneous knockout is defeat; either outcome clears all hazards.

The viewport remains **1280×864**: a 720px playfield plus the compact 144px
area-ground/dialogue extension. Centered translucent dialogue, white exploration
controls, contextual Press E prompts, supplied **m5x7**, original art/frames, and
supplied music remain. The outdated turn-based combat notes were deliberately
replaced with realtime instructions; the reviewed trail and victory text remain.
No new audio or reference-game assets were added.

## Edit in Godot

- `scenes/combat/battle.tscn`: HUD, coaching, pause/result menus, backdrop.
- `scenes/combat/arena.tscn`: board rectangle, fighter nodes, spawn cells, timers,
  pattern sequence, projectile scene, and Shift cooldown.
- `resources/combat/`: board layout, fighter stats, and separate lane/column attack
  Resources. Duplicate a resource to tune a separate encounter without altering
  the shared defaults. Apply configuration changes between runs, not mid-fight.
- `scenes/characters/battle_arthur.tscn` and `scar.tscn`: editable AnimatedSprite2D
  nodes using the original SpriteFrames. Animation never gates gameplay input.
- `scenes/ui/dialogue_box.tscn`: actual container/label/button layout.
- `scenes/demo.tscn`: authored HUD, music player/button, spawn markers, and typed
  DialogueLine resources for the prototype conversation.

`scripts/combat/arena.gd` owns the running encounter and exposes `start()`,
`stop()`, `set_suspended()`, copied `get_state()`, configuration diagnostics, and
the outcome signal. Native physics timers drive cooldowns and enemy windup/recovery.
Projectile collision uses swept **grid** coordinates instead of pixel colliders:
this avoids tunneling and keeps atomic Shift/occupancy rules independent of sprite
size or animation. Pixel locations derive from the authored board rectangle.
The small row-slide animation is presentation only; combat continues through it.

See the [approved realtime plan](docs/plans/abandoned-village-realtime.md),
[authoring guide](docs/combat-authoring.md), [tasks](TODO.md),
[tests](tests/README.md), and [asset provenance](assets/README.md).

## Scope and release

This is the approved **first Scar slice**, reached through the existing prototype,
not the complete Abandoned Village chapter. The staged story is Ker introduction
→ village enemies/shops → mandatory Scar → Raze. Products offered before Raze
combat avoid both Raze and Ker fights; severely injuring Raze makes Ker unavoidable.
Shops, inventory, currency, other enemies, Raze/Ker fights, and persistence are not
implemented. The pink mantis is an optional roaming elite in the plan. Ker's poem
is retained there verbatim; no Haze/Raze or Lumenfly/mosquito identity is assumed.

The earlier coastal prototype remains in `scenes/main.tscn`. Legacy rules/history
remain in [the old specification](docs/plans/scar-demo.md) and Git, not running code.
Preserve the original `builds/demoV1.zip`; export this version to a different path.
The **Web** preset is single-threaded Compatibility HTML5; see the
[build notes](docs/builds/itch-html5.md). Full hosted itch.io testing, independent
newcomer/balance/audio testing, credits, and redistribution rights remain release
work. A native test or successful export does not establish those approvals.
