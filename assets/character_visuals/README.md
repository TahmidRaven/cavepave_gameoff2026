# Character visualization assets

Original files are copied unchanged from Downloads:

| Original | Size | Frames / timing |
| --- | --- | --- |
| arthur.png | 200 x 200 px | Still image |
| haze.png | 200 x 200 px | Still image |
| arthur_walk.gif | 100 x 100 px | 6 frames, 100ms each (10 FPS) |
| haze_sprite.gif | 100 x 100 px | 6 frames, 100ms each (10 FPS) |

Godot does not natively import animated GIFs as sprite animations. The original
GIFs are retained as reference files; the following derived assets provide their
frames in Godot-compatible form, preserving their displayed pixels and timing:

- `arthur_walk_sheet.png`: 600 x 100 px, six 100 x 100 frames.
- `haze_sprite_sheet.png`: 600 x 100 px, six 100 x 100 frames.
- `arthur_walk.tres`: SpriteFrames with the `walk` animation, looping at 10 FPS.
- `haze_sprite.tres`: SpriteFrames with the `sprite` animation, looping at 10 FPS.

Assign a `.tres` resource to an `AnimatedSprite2D` node's **Sprite Frames** property.
Use **Nearest** texture filtering for pixel art. These are visual assets only;
no characters have been placed in the terrain and no gameplay has been added.

Arthur's separately supplied stand and seven-frame walk sprites are in
`res://assets/character_animations/arthur/`, not in this visualization set.
