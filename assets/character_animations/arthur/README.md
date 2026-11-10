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

The active scene uses the updated `idle` (frames 0-4) and `walk` (17-22) animations.
`run` reuses frames 17-22 at 16 FPS. `jump` retains its existing single pose while
the controller animates its height; no new jump range was specified. The original
`stand` animation remains available.

`attack` contains frames 5-15, non-looping. It is ready to preview in the
SpriteFrames editor, but no attack input, combat state, hitbox, or damage logic
has been added to the controller.

## Source assets

### Updated 23-frame delivery

- `frames/pixil-frame-0.png` through `frames/pixil-frame-22.png`: 23 original
  **125 x 100 px RGBA** frames with transparency, copied unchanged.
- `arthur_frames_review.tres`: a `review` animation containing all 23 frames in
  numeric order. Its 10 FPS speed is only a review default, not supplied timing.
  It is non-looping and is not a combined gameplay walk animation.
- Confirmed active ranges in `arthur_sprite_frames.tres`:

  | Animation | Source frames | Playback |
  | --- | --- | --- |
  | idle | 0-4 | 10 FPS, looping |
  | walk | 17-22 | 10 FPS, looping |
  | run | 17-22 | 16 FPS, looping |
  | attack | 5-15 | 10 FPS, non-looping |

- Timing uses project defaults; source PNGs do not contain animation timing.
- Frame 16 remains imported and available in the review resource, but is not
  assigned to a gameplay animation.
- The new canvas is 25 px wider but remains 100 px tall. No cropping, rescaling,
  or background replacement has been applied.

### Retained original sources

- `stand/arthur_stand.png`: 100 x 100 px, one RGB still image.
- `walk/pixil-frame-0.png` through `walk/pixil-frame-6.png`: seven 100 x 100 px
  RGBA frames, copied unchanged and ordered numerically from 0 through 6.
- `arthur_sprite_frames.tres`: a Godot SpriteFrames resource with `idle`, `walk`,
  `run`, `jump`, `attack`, and the original `stand`. Idle, walk, run, and attack use
  the confirmed updated ranges above; original files are retained without edits.

Assign `arthur_sprite_frames.tres` to an `AnimatedSprite2D` node's **Sprite Frames**
property to preview its animations. Use **Nearest** texture filtering.

Original backgrounds and alpha are preserved. The stand image is RGB and has an
opaque dark background; it has not been cut out or made transparent.

### November demo ranged delivery

`ranged/pixil-frame-0.png` through `ranged/pixil-frame-11.png` retain the supplied
150 x 100 canvas and alpha. The non-looping `ranged` clip uses a provisional
12 FPS; the delivery does not supply authored timing. Its visible firing flash
appears on frame 7. Battle presentation must use a consistent ground anchor
when changing between the 125-pixel base canvas and 150-pixel ranged canvas.

The 23 base frames already match the new delivery and were not replaced.
The review clip is restored to numeric 0-22 order, retaining resource UIDs.
The exploration controller still supplies movement only; combat belongs to the
separate battle scene.

The similarly named terrain files in `res://assets/tiles/terrain/` are untouched.
The GIF visualization has six frames and is retained separately; it is not used
to replace or omit any of these seven supplied walking PNGs.
