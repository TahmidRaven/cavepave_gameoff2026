# Arthur animation assets

## Reusable character scene

`res://scenes/characters/arthur.tscn` contains a top-down `CharacterBody2D`,
`AnimatedSprite2D`, and a 28 x 12 px feet-level collision footprint. The scene
origin is at Arthur's feet for placement and future Y-sorting. Pixel art uses
Nearest filtering, and `idle` plays by default.

Arthur is instanced in `res://scenes/main.tscn`. His controller is
`res://scripts/characters/arthur_controller.gd`, with explicit `IDLE`, `WALK`,
`RUN`, and `JUMP` states and a `state_changed` signal.

- **WASD / arrow keys:** walk, including normalized diagonal movement.
- **Shift + movement:** run (300 px/s versus walking at 180 px/s).
- **Space:** jump; air movement is allowed, double-jumping is not.
- **Right/middle mouse drag / wheel:** pan / zoom the overview camera.

Movement accelerates and brakes. Main limits Arthur's ground position to the map
bounds. The standalone scene leaves bounds unset so it can be reused elsewhere.
Speeds, acceleration, braking, and jump settings are exported on Arthur.

This is a top-down jump: the sprite rises and falls while the feet collider and
shadow remain at ground level. It is not a platformer jump, does not clear ground
colliders, and does not add ocean/road collision rules.

`idle` uses walk frame 0; `run` reuses all seven walk frames at 16 FPS; `jump` holds a
walk pose while the controller animates its height. These are working states,
not newly drawn run/jump art. The original `stand` animation remains available.

## Source assets

- `stand/arthur_stand.png`: 100 x 100 px, one RGB still image.
- `walk/pixil-frame-0.png` through `walk/pixil-frame-6.png`: seven 100 x 100 px
  RGBA frames, copied unchanged and ordered numerically from 0 through 6.
- `arthur_sprite_frames.tres`: a Godot SpriteFrames resource with `idle`, `walk`,
  `run`, `jump`, and the original `stand`. Walk loops at 10 FPS, matching the
  timing of the accompanying reference GIF.

Assign `arthur_sprite_frames.tres` to an `AnimatedSprite2D` node's **Sprite Frames**
property to preview its animations. Use **Nearest** texture filtering.

Original backgrounds and alpha are preserved. The stand image is RGB and has an
opaque dark background; it has not been cut out or made transparent.

The similarly named terrain files in `res://assets/tiles/terrain/` are untouched.
The GIF visualization has six frames and is retained separately; it is not used
to replace or omit any of these seven supplied walking PNGs.
