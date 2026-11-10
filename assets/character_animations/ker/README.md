# Ker idle animation

Four original **100 x 100 px RGBA** frames with transparency, copied unchanged
into `idle/pixil-frame-0.png` through `idle/pixil-frame-3.png`.

Use `res://assets/character_animations/ker/ker_sprite_frames.tres` on an
`AnimatedSprite2D`, with **Nearest** texture filtering. The `idle` animation loops
through frames 0-3 in numeric order at **10 FPS as a default**; source PNGs do not
provide timing. No Ker controller or level placement has been added.
