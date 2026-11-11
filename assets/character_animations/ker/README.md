# Ker idle animation

Four original **100 x 100 px RGBA** frames with transparency, copied unchanged
into `idle/pixil-frame-0.png` through `idle/pixil-frame-3.png`.

Use `res://assets/character_animations/ker/ker_sprite_frames.tres` on an
`AnimatedSprite2D`, with **Nearest** texture filtering. The `idle` animation loops
through frames 0-3 in numeric order at **10 FPS as a default**; source PNGs do not
provide timing. `scenes/characters/ker.tscn` now uses these frames for the supplied
village introduction in `scenes/demo.tscn`, with a ground anchor at `(50,96)`.
This is an idle conversation actor, not a Ker bow-combat controller or new art.
