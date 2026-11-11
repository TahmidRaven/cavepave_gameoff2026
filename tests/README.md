# Godot tests

Use **Godot 4.7.2 stable**. Import first:

```sh
godot --headless --editor --path . --import
```

Run each scene suite with `godot --headless --path . --script res://<path>`:

| Suite | Public behavior |
| --- | --- |
| `tests/characters/test_animation_imports.gd` | Arthur/Haze/Ker frames, order, transparency, loops |
| `tests/characters/test_arthur_controller.gd` | Existing exploration input/movement/animation lifecycle |
| `tests/characters/test_demo_assets.gd` | Original ranged/Scar frame counts, playback, firing cues |
| `tests/combat/test_realtime_arena.gd` | Held movement/fire, travel and one-hit shots, Shift wrapping/ownership/cooldown, facing after wrap |
| `tests/combat/test_realtime_encounter.gd` | Locked lane/column warnings, autonomous patterns, dodging, damage/protection, no Shift invulnerability |
| `tests/combat/test_realtime_lifecycle.gd` | Outcomes/hazard cleanup, retry, input release gating, suspension, simultaneous knockout |
| `tests/combat/test_combat_authoring.gd` | Packed scene sprites/UI, actual configurable 6×3 encounter, stats, invalid spawn rejection |
| `tests/combat/test_realtime_playthrough.gd` | Full production-default victory, retry, defeat via actual running battle |
| `tests/world/test_demo_flow.gd` | Preserved dialogue/music/exploration, controls, immediate prompts, rendered touch/floor check |
| `tests/world/test_realtime_flow.gd` | Actual village/forest → realtime fight, held E, physical fire/pause, nonblocking coaching, focus notification, retry/return/replay |

These replace the old turn-rule/preview/action-lock/tutorial assertions; the
obsolete turn engine is removed rather than tested as a parallel game mode.
Tests operate through approved scenes/resources, input, snapshots/signals, and
actual flow, not mocks, private helper calls, or waits on presentation completion.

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
```

The production-default test uses scripted controls and records simulated fight
duration. It checks a reproducible winnable route, not human reaction difficulty.
Its unattended driver explicitly chooses Resume if desktop automation steals OS
focus; the separate encounter-flow suite tests actual suspension and input gating.
Rendered captures support layout/visibility judgments, not final animation/audio
quality. Native focus notification tests complement, not replace, actual exported
browser focus/input checks. See [HTML5 checks](../docs/builds/itch-html5.md).
