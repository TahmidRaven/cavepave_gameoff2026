# November demo assets

## November 26 Cave Pave handoff

`cavepave/manifest.json` records 300 imported files from `V:/Assetst`, including
safely unpacked nested animation ZIPs, unchanged art/one-shot SFX, Vorbis music
derivatives, and extracted HTML map data. Original deliveries are untouched.
See [world authoring](../docs/cavepave-world.md) for runtime use and regeneration.

## Earlier November handoff

`november_handoff_manifest.json` records every source file from the approved
`10thNov_jamAssets` delivery, its project destination, size, and SHA-256 hash.
Source images, transparency, duplicate frames, and audio are copied unchanged.
The native Credits screen and [`CREDITS.md`](../CREDITS.md) identify the exact
user-supplied team roster plus online runtime asset/font creators and sources.

- `character_animations/`: gameplay frame deliveries, including Arthur ranged
  and Scar's explicitly named idle/prep/shoot/walk folders.
- `character_visuals/`: portraits and visual references, not automatically world
  actors. Wabbles is one image containing three figures.
- `environments/`: village props/backdrop and scene-sized forest layers.
- `tiles/village/`: ground and leaf variants; collision is defined by the demo,
  not supplied by these images.
- `ui/attack_icons/`: supplied attack-category images. The Arc icon does not
  imply an implemented Arc attack.
- `audio/`: the supplied title music, earlier music demo, and footstep examples.
- `fonts/`: the separately supplied m5x7 font, source hash, author, and upstream
  license evidence. See `fonts/README.md`; it is not part of the 124-file manifest.
- `external/combat_polish/`: separately imported CC0 Kenney tiles, kurohina sparks
  and CptDrunkBear explosions, documented derivatives and source/hash manifest.
  See its README for license declarations and reproducible import instructions.

Arthur's existing 23 base frames match the delivery. The ranged canvas is wider;
presentation uses explicit ground anchors instead of cropping or resizing files.
Scar is the display name. Animation rates are prototype defaults, not artist-
authored timing. Fully transparent forest layers are retained but not drawn.

No license/attribution files were included in the delivery. Confirm final team
credits and public redistribution permissions before the jam release. No new
music, voice, or sound-effect assets are generated for this demonstration.

To verify/reproduce an import with Python:

```sh
python tools/import_november_assets.py PATH_TO_10thNov_jamAssets
```

The importer refuses to overwrite differing assets or a manually edited Scar
animation resource. Open Godot afterward to import native textures/audio.
