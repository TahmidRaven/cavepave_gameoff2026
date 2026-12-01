# December 1 audio update

The `music_sfx` handoff is imported into `assets/cavepave/audio_update/`.
All 24 supplied WAV files are recorded in `manifest.json`, with source/runtime
SHA-256 hashes, sizes, sample format and duration. Earlier assets under
`assets/audio/`, `assets/cavepave/music/` and `assets/cavepave/sfx/` are retained.
No level generation, terrain, fences, character placements or dialogue text changed.
The subsequent safe-puddle request changes runtime traversal and contact shaders,
not the authored terrain or artwork.
Music credit remains **mergan**.

## Routing

| Supplied audio | Runtime use |
| --- | --- |
| `music_titlescreen.wav` | Initial title screen and its credits |
| `music_mainmenu.wav` | In-game Escape menu and its credits; gameplay audio pauses |
| `music_firstbiome.wav` | Village, grove, wheat maze and wheat field |
| `music_cave.wav` | Quay/boat opening, cavern and depths, retaining their existing routing |
| `music_scar.wav` | Scar encounters, independent of the area's battle backdrop |
| `music_raze.wav` | Updated existing battle-biome fallback for Haze/Thrantis; no new Raze encounter |
| `music_shop.wav` | Imported and available, unused because there is no shop gameplay |
| `ambient_forest.wav` | Outdoor forest ambience, stopped indoors and paused during combat |
| `sfx_footstep.wav` | Default/unknown-surface footstep fallback |
| `sfx_grassfootstep.wav` | Forest-biome footsteps, including village/maze/wheat rooms |
| `sfx_sandfootstep.wav` | Shore/quay footsteps |
| `sfx_cavefootstep.wav` | Cavern/depths footsteps |
| `sfx_gunshot.wav` | Weapon fire and actual launched burst/bolt shots; enemy projectile volleys |
| `sfx_damagesound.wav` | Accepted damage to Arthur, not blocked/invulnerable hits |
| `sfx_hitsound.wav` | Accepted damage to the opponent |
| `sfx_sword.wav` | Actual slash-field impact, not its warning/windup |
| `sfx_explode.wav` | Bomb destruction, blast impacts and triggered traps, not empty armed traps |
| `sfx_fallingblocks.wav` | A cracked combat tile becoming broken when vacated |
| `ui_button1.wav` | Title/menu button activation, including Back and the music toggle |
| `ui_button2.wav` | Pointer/keyboard menu focus and existing non-projectile spell cast cue |
| `ui_kerblip.wav`, `ui_scarblip.wav` | Corresponding speakers' typewriter voice |
| `ui_razeblip.wav` | Raze speaker mapping ready for future dialogue; no current Raze lines |
| `ui_textbilp.wav` | Generic voice for Arthur, Haze, Thrantis and other speakers; delivery spelling retained |

The title and main-menu WAVs have different audio samples, not merely different
metadata. Their separate derivatives are both retained. No new themes were
invented for Haze/Thrantis: they keep the previously authored Raze-theme fallback.
Footsteps are biome-based, not per painted tile; their grounded-displacement,
wall-blocking and jump rules are unchanged.

## Encoding and mix

- Eight music/ambience WAVs become stereo 44.1 kHz Vorbis quality-5 derivatives,
  following the earlier handoff workflow. Their WAV originals remain in the
  supplied delivery. Sixteen SFX/UI WAVs are copied byte-for-byte, including their
  24-bit source format. Godot import settings are versioned alongside the assets.
- Runtime source assets total **12,058,432 bytes**, versus **133,761,774 bytes** in
  the handoff (about 91% smaller). No normalization, trimming or loop-point edits
  are applied to the delivered files. Runtime music/ambience use private looping
  stream copies; one-shots do not loop.
- Initial gains account for the handoff's relatively quiet effects: music
  **−12 dB**, ambience **−6 dB**, footsteps/menu **−3 dB**, dialogue **+3 dB**.
  Combat players expose individual gains in `scenes/combat/arena.tscn`:
  weapon/hit/cast **−3 dB**, damage/sword/explosion **0 dB**, collapse **+3 dB**.
  These are starting levels, not a human-approved final mix.
- **M** continues to mute music and ambience only, not SFX or dialogue. Pause
  freezes active gameplay audio. Resuming combat keeps outdoor ambience paused.
  Title/menu and gameplay music do not run audibly together.
- Dialogue uses one monophonic voice, at most once every **0.1 seconds**, only
  for newly revealed non-whitespace text. Reveal-all, page changes, empty dialogue,
  closing and teardown stop it. Combat has seven reusable players, reset on
  retry/return/outcome and cleared on teardown.

## Re-import and verification

```bash
python tools/import_audio_update.py "path/to/music_sfx"
python -m unittest discover -s tests/tools -p test_audio_update.py -v
```

The importer uses the existing `imageio-ffmpeg` dependency. Conversion is
deterministic, and a repeated import verifies bytes rather than overwriting
different existing files. The original delivery and earlier repository assets
are never modified.

Run `tests/audio/test_audio_update.gd` through Godot with `--fixed-fps 60` for
resource import/duration, looping, music handoff, biome routing, speaker selection,
actual impact timing, music-only mute, pause/resume, airborne/stationary footsteps
and lifecycle checks. Python checks verify all runtime hashes and unmodified
one-shot source hashes. Logs are local in `builds/qa-audio-update-2026-12-01/`.
Headless/Dummy-driver tests establish routing and timing, **not human mix quality**.
No release ZIP was rebuilt for this update; older archives still contain older audio.
