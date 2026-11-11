# Free online combat presentation assets

All selected source assets are declared **CC0-1.0**, allowing commercial use,
modification and redistribution without mandatory credit. Credit is retained here:

| Work | Creator | Source / license declaration |
| --- | --- | --- |
| Roguelike Caves & Dungeons | Kenney Vleugels / Kenney | https://opengameart.org/content/roguelike-caves-dungeons-pack |
| Spark effect | kurohina | https://opengameart.org/content/spark-effect |
| Pixel Explosion | CptDrunkBear | https://opengameart.org/content/pixel-explosion |

CC0 deed/legal text: https://creativecommons.org/publicdomain/zero/1.0/ and
https://creativecommons.org/publicdomain/zero/1.0/legalcode . Kenney's original
bundled `License.txt` is retained byte-for-byte. The other downloads have no bundled
license file; their source-page CC0 declarations are recorded above. These are
publisher declarations/provenance, not an independent chain-of-title warranty.

`manifest.json` records download URLs, source/archive hashes and per-file hashes.
`tools/import_combat_polish_assets.py` reproducibly imports only the used subset;
download caches stay under ignored `builds/asset-sources/`. It refuses to replace
different existing files and verifies pinned SHA-256s before importing cached or
downloaded sources. Requires Python 3 and Pillow (`python -m pip install Pillow`).
Originals are never edited, rescaled or reordered.

## Usage and modifications

- Original Kenney atlas: 16×16 tiles on a 17-pixel stride. Board intact floor is
  `(9,2)`; cracked floor is `(11,3)`, both native Godot AtlasTextures.
- `derived/broken_floor.png` copies cracked tile `(11,3)` and enlarges its opening
  into a jagged pit using the original `(12,3)` hole color, with a hand-painted
  pixel rim. This is a documented CC0 derivative, not a reference-game asset.
- Original spark strip: nine 32×32 RGBA frames in order. `spark_neutral.png` sets
  RGB to white, preserving every alpha byte, frame and duplicate for runtime tints.
- Explosion: fifteen original 128×128 PNG frames, numerically ordered 0–14 and
  renamed with two-digit suffixes; no source pixel/alpha edits.

Nearest filtering and native SpriteFrames/AnimatedSprite2D playback are used.
No audio, AI-generated images, character replacements or reference-game files
are included. Original November handoff assets remain unchanged.
