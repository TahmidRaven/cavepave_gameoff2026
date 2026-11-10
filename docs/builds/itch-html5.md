# itch.io HTML5 demo

Requested target: browser-playable ZIP, not a Windows download. Building a package
does not authorize uploading or publishing it to itch.io.

## Export

Use Godot **4.7.2 stable** and matching `4.7.2.stable` web export templates.
The committed **Web** preset disables threads and GDExtensions; the game uses
the Compatibility renderer. No cross-origin isolation headers should be needed.

```powershell
New-Item -ItemType Directory -Force builds/itch-html5
& 'T:\GODOT\Godot_v4.7.2-stable_win64_console.exe' --headless --editor --path . --import
& 'T:\GODOT\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release Web builds/itch-html5/index.html
Compress-Archive -Path builds/itch-html5/* -DestinationPath builds/SHIFT-demo-html5.zip
```

For the delivered archive, export from a clean snapshot of the recorded Git
commit so unrelated local `project.godot` serialization does not enter the build.
Record the source commit and archive checksum in a sidecar build manifest.
Do not commit generated binaries or silently overwrite an earlier release ZIP.

## itch.io settings

- Kind of project: **HTML**.
- Upload the ZIP and enable **This file will be played in the browser**.
- `index.html` and its `.js`, `.wasm`, `.pck`, and other exported companions must
  be at the ZIP root, not nested inside an enclosing directory.
- Intended viewport: **1280 × 864**; enable fullscreen for smaller screens.
- Desktop keyboard/mouse are the supported play controls. The dialogue Continue
  button also supports touch; full mobile exploration is not implemented.
- Browsers can require a click/key gesture before music becomes audible.

## Verification and limits

Delivered archive: `builds/SHIFT-demo-html5.zip` (18,383,780 bytes), built from
clean pushed source commit `db645aa85bbed3eb53730e03ca1e286ea0c43adb`.
SHA-256: `90bd439094703f9a01c762e4d56fa2fdfc43c2d305f35ee879bcb1d24d7db912`.
The sidecar `builds/SHIFT-demo-html5.build.json` records file/template hashes,
source identity, checks performed, and exclusions. ZIP CRCs and required root
files passed; native validation passed eight suites and three rendered journeys.

Actual Chromium smoke passed engine/canvas startup without cross-origin
isolation, centered dialogue/white controls, keyboard village-to-forest travel,
Press E prompts, forest ground, encounter entry/coached movement, confirmed Attack
(Scar 8 → 6 HP), and a Safe left-Shift preview. No browser console warnings/errors
were reported. The tab closed before Shift confirmation or a complete browser
victory; the hosted itch.io iframe was not tested. Native game/test tab/temporary
HTTP server are closed. Nothing was uploaded or published.

Check import/export logs for errors, verify ZIP structure and CRCs, and serve the
export over HTTP for a browser smoke test. Opening `index.html` via `file://` is
not a valid WebAssembly test. Check browser console/network errors and play the
village → forest → dialogue → fight → result/return flow where available.

Native scene tests do not establish packaged-browser compatibility. Record the
actual browser checks performed rather than treating a successful export as a
complete playtest. Final authored timing/audio quality, independent newcomer
testing, and art/audio redistribution permissions and credits remain release work.
