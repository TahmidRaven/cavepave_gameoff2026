# Controller tests

Run with the Godot executable on PATH:

```sh
godot --headless --path . --script res://tests/characters/test_arthur_controller.gd
godot --headless --path . --script res://tests/characters/test_animation_imports.gd
```

The in-engine test runs Main and verifies Arthur's complete input/state lifecycle,
animation playback, movement speed and facing, top-down jumping and landing,
double-jump prevention, world bounds, and separation from camera controls. It
advances through engine physics frames, without wall-clock sleeps or mocks.

The animation import test verifies Arthur, Haze, and Ker resources, source frame
ranges and order, image dimensions/transparency, and looping modes.
