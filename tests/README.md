# Godot tests

Run with the Godot executable on PATH:

```sh
godot --headless --path . --script res://tests/characters/test_arthur_controller.gd
godot --headless --path . --script res://tests/characters/test_animation_imports.gd
godot --headless --path . --script res://tests/characters/test_demo_assets.gd
godot --headless --path . --script res://tests/combat/test_battle_rules.gd
godot --headless --path . --script res://tests/world/test_demo_flow.gd
```

The in-engine test runs Main and verifies Arthur's complete input/state lifecycle,
animation playback, movement speed and facing, top-down jumping and landing,
double-jump prevention, world bounds, and separation from camera controls. It
advances through engine physics frames, without wall-clock sleeps or mocks.

The animation import test verifies Arthur, Haze, and Ker resources, source frame
ranges and order, image dimensions/transparency, and looping modes.

The demo asset suite checks Arthur ranged and Scar action resources, playback
completion, and firing cues. The battle-command suite covers movement, Claim,
row wrapping, ownership/occupancy, fixed warnings, both outcomes, invalid inputs,
snapshot isolation, and full reset, including a worked winning route.

The demo-flow suite runs the actual village/forest/dialogue/battle scenes with
real physics, animation playback, and keyboard/mouse events. It covers mode
gating, dialogue reveal/advance, supplied music/mute, Shift preview cancellation,
defeat, retry, victory, replay, and return to the forest. It does not prove
artistic quality, speaker output, balance, redistribution rights, or exports.

After adding resources, run `godot --headless --editor --path . --import` first.
Check its log for parser/resource errors even if Godot returns exit code zero.

To exercise rendering and save review screenshots, omit `--headless` and pass an
output folder (outside the repository) after `--`:

```sh
godot --path . --script res://tests/world/test_demo_flow.gd -- PATH_TO_SCREENSHOTS
```

The screenshot path is optional. Captures cover dialogue transparency, village,
forest, battle, preview, shifted rounds, defeat, and victory. The current demo
uses 1280 × 960: a 1280 × 720 playfield plus a separate 240-pixel dialogue dock.
