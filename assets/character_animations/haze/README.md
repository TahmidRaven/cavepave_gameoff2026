# Haze animation assets

Eleven original **100 x 100 px RGBA** frames with transparency, copied unchanged
into `frames/pixil-frame-0.png` through `frames/pixil-frame-10.png`.

Use `res://assets/character_animations/haze/haze_sprite_frames.tres` on an
`AnimatedSprite2D`, with **Nearest** texture filtering:

| Animation | Source frames | Playback |
| --- | --- | --- |
| idle | 0-3 | Looping |
| prep | 4-10 | Non-looping, holds final pose |

The idle/prep split is inferred from the visible pose change at frame 4 and is
provisional until confirmed by the artist. Both use **10 FPS as a default**;
source PNGs do not provide timing. Adjust animation speed in the SpriteFrames
editor as needed. No Haze controller or level placement has been added.
