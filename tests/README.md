# Godot tests

Use **Godot 4.7.2 stable**. Import first:

```sh
godot --headless --editor --path . --import
```

Run each scene suite with `godot --headless --path . --script res://<path>`:

| Suite | Public behavior |
| --- | --- |
| `tests/world/test_main_screen.gd` | Project startup, native main/credits/back controls, exact five-person ordered roster/roles, imported source/license links, scroll/focus/music/mute, keyboard Play into actual Ker, duplicate guard/config diagnostics and native Quit |
| `tests/world/test_menu_resume.gd` | Actual full-game Escape menu/credits/Resume in dialogue, exploration and combat; frozen progress/typewriter/hazards/audio, same instance, two-way mute, no Space-jump or held move/fire leak |
| `tests/characters/test_animation_imports.gd` | Arthur/Haze/Ker frames, order, transparency, loops |
| `tests/characters/test_arthur_controller.gd` | Existing exploration input/movement/animation lifecycle |
| `tests/characters/test_demo_assets.gd` | Original ranged/Scar frame counts, playback, firing cues |
| `tests/combat/test_realtime_arena.gd` | Whole-board movement, physical WASD/Q/C, Space fire without shuffle, R shuffle without fire, retired X, inward half-facing and terrain |
| `tests/combat/test_spell_deck.gd` | Two slots, right-slot compaction, empty-slot keys, costs, regeneration, manual/automatic shuffle |
| `tests/combat/test_spell_effects.gd` | Power/burst scaling, shield loss, explicit shuffle artifact timing, targeted strike, healing cap, reset |
| `tests/combat/test_realtime_encounter.gd` | Locked charge/rain warnings, independently moving Scar, cardinal splits and terrain damage |
| `tests/combat/test_spatial_attacks.gd` | Multi-row travelling waves/dodge, vertical shots, neutral bomb chain and cleanup |
| `tests/combat/test_realtime_lifecycle.gd` | Outcomes/hazard cleanup, retry, input release gating, suspension, simultaneous knockout |
| `tests/combat/test_combat_authoring.gd` | Packed scene sprites/UI, actual configurable 6×3 encounter, stats, invalid spawn rejection |
| `tests/combat/test_combat_presentation.gd` | Distinct editable pixel tiles, actual impact/cast/break VFX, pause/charm, animation cleanup, shared cap and invalid configuration |
| `tests/combat/test_boss_balance.gd` | Authored 800-HP Scar / 600-HP Arthur and 60s ideal free-weapon budget |
| `tests/combat/test_realtime_playthrough.gd` | Full production-default victory, retry, defeat via actual running battle |
| `tests/world/test_demo_flow.gd` | Preserved dialogue/music/exploration, bottom pipe-separated controls, full-width center/shared edges/baselines, immediate prompts and rendered touch/floor fit |
| `tests/world/test_ker_opening.gd` | Actual opening uses Ker and the supplied verse minus only the user-removed first-page line; exact approved source, eleven pages, speaker, compact fit and exploration handoff |
| `tests/world/test_realtime_flow.gd` | Actual village/forest → compact realtime fight, held E, physical Space/pause, focus, 600-HP retry/return/replay |

These replace the turn-rule/preview/action-lock and rejected custom row-Shift
assertions; neither obsolete engine remains as a parallel game mode. Current
contract: [reference combat](../docs/plans/reference-combat.md).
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

Pass `-- --weapon-only` to the production playthrough for a no-spell/no-shuffle
route (a capture directory may precede the flag). Current 600/800-HP headless
measurements: full kit **20.27s / 20.67s, 24 casts, four shuffles, 600 HP**; weapon-only
**74.08s, zero casts/shuffles, 480 HP**. Both outcomes and full retry pass. Production
hands are randomized, not a deterministic timing guarantee or human balance test.
Current rendered full-kit run: **23.48s, 26 casts, four shuffles, 600 HP**.
The authoring suite also verifies real viewport pointer targeting for both native
spell tooltips; rendered tooltip capture is available through its capture argument.

Historical 200/800-HP measurements, before the latest control/health/HUD revision:
headless full kit 17.23–18.77s, 21–23 casts, three shuffles, 200 HP remaining;
weapon-only 74.08s headless / 74.03s rendered, zero casts/shuffles, 80 HP remaining. A normal-speed rendered
full-kit final recheck took 17.47s, 22 casts, three shuffles, 200 HP. Production deck order
is randomized; these are observed runs, not guaranteed deterministic timing.
