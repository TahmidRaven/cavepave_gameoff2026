# Cave Pave animation review catalogue

Open `builds/animation-catalog/index.html` in a browser. This generated, self-contained
offline page embeds its artwork, font, data and player. It needs no server, login,
source drive or public hosting. It is a local selection tool, not a redistribution license.

The catalogue includes all discovered native SpriteFrames clips, loose animation
deliveries and the principal procedural combat/environment effects. Static portraits,
mixed review strips and layered scenery are explicitly separated from playable cycles.
Identical nested archive folders are grouped as aliases; originals are never deleted.

Origins distinguish team-supplied artwork, runtime code effects, artist-plus-code
motion, credited third-party CC0 effects and assets that could not be mapped to a
supplied provenance manifest. Current usage annotations describe the actual demo,
not merely the existence of a resource. Loose-folder FPS is suggested, not artist timing.

Play/pause, speed, frame stepping, scrubbing and backdrop controls affect previews
only. Use/Skip and notes are stored in browser local storage; Export my choices
downloads a JSON review without altering any game scene or resource. Export before
moving the HTML to a different browser/device or clearing browser storage.

## Regenerate

```sh
godot --path . --fixed-fps 60 --script res://tools/export_animation_catalog.gd
python tools/build_animation_catalog.py
python -m unittest discover -s tests/tools -p test_animation_catalog.py
```

Run the Godot export **with rendering**, not `--headless`, to capture real shader and
procedural effects. Headless mode can export native SpriteFrames only. The catalogue
does not substitute CSS approximations for Godot VFX. The mixed captures retain their
artist attribution; isolated board effects use catalogue-size geometry, not a full battle.

During development, `python tools/serve_animation_catalog.py --open` serves the source
page on an available loopback port. The generated offline page is the portable handoff.
Screenshots/pointer interaction require a visible browser window; DOM and data checks
do not substitute for that visual check.
