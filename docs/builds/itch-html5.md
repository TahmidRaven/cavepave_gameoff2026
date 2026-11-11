# itch.io HTML5 demo

Requested target: browser-playable ZIP, not a Windows download. Building a package
does not authorize uploading or publishing it to itch.io.

## Current HTML5 package

- **ZIP:** `builds/SHIFT-menu-resume-34755bc-html5.zip` — **18,474,906 bytes**.
- **SHA-256:** `3a5933a7e308fecc8ddf22c7d5470cd32cf786499bb1b40cdcc766f6d8a89fd6`.
- **Clean runtime source:** `34755bc1856ee194b7bfd4ba830d50e67025d110`, built from
  a fresh Git archive using matching Godot 4.7.2 templates, Compatibility rendering
  and threads disabled. Manifest: `builds/SHIFT-menu-resume-34755bc-html5.build.json`.
- ZIP/manifest copied without overwriting to
  `T:\GODOT\PROJECTS\github-gameoff-2026\builds\`. Both current copies remain
  hash-identical after the user-requested older-package cleanup below.
- Includes Esc → Resume/Credits/Quit during actual dialogue/exploration/combat,
  same-instance progress/audio/mute restoration, held-input/focus safeguards and
  no upper exploration banner. Nearby outlined prompts remain; main-menu title
  and essential combat HP/mana are retained. Existing credits, approved Ker text,
  controls, 600/800 HP, positions and assets are preserved.
- Fresh-snapshot clean import, **all 18 suites**, single-threaded Web export,
  actual exported-PCK native startup, ZIP CRC/root layout and both copy hashes
  pass. Thirteen files include nine runtime companions at ZIP root plus credits
  and engine/Kenney license notices. Original handoff/online asset hashes match.
- Four normal-speed native journeys cover menu/credits/Resume/focus, main startup,
  dialogue/world and battle flow. Separate reviews fixed duplicate focus-loss
  stealing wrapper focus; rechecks have no findings. Accelerated MP3 teardown
  warnings remain recorded per suite rather than being called clean logs.
- No current browser gameplay/actual OS-focus matrix, hosted iframe, human
  balance/audio or overall redistribution sign-off is claimed. Native PCK startup
  does not test WebAssembly. No upload/publication.

## Package retention · updated 2026-11-11

At the user's request, only `SHIFT-menu-resume-34755bc-html5.zip` and its build
manifest are retained as packaged builds in this worktree's `builds/` folder and
`T:\GODOT\PROJECTS\github-gameoff-2026\builds\`. Older ZIPs and their associated
manifests were deleted wherever present: `demoV1`, `SHIFT-demo-html5`,
`SHIFT-realtime-scar-1d37368`, `SHIFT-reference-scar-9cb1a3e` and
`SHIFT-main-screen-5b282a2`.

The latest ZIP and manifest were verified before and after cleanup; its SHA-256
above is unchanged. Source assets, QA captures/logs and unpacked export folders
were not removed. Build artifacts are Git-ignored; this repository tracks the
documentation, not the local ZIPs. No upload or publication is implied.

The sections below and the latest manifest's previous-archive hashes are
historical build-time evidence, not a claim that the deleted packages still
exist. Earlier archive paths are retained for traceability only.

## Earlier main-screen package · 5b282a2 · deleted locally

- **ZIP:** `builds/SHIFT-main-screen-5b282a2-html5.zip` — **18,473,359 bytes**.
- **SHA-256:** `d7c339fab6027caf45e516c9eee7883287492e9f8c7ddd17e4d0de51dd8a3268`.
- **Clean runtime source:** `5b282a2da286c1188f57b1cfccdffbcfa917c087` on
  `feature/realtime-scar`, exported from a fresh Git archive snapshot with matching
  Godot 4.7.2 templates, Compatibility renderer and threads disabled.
- **Manifest:** `builds/SHIFT-main-screen-5b282a2-html5.build.json`, with template,
  preset, archive and per-file hashes plus the exact source/test/verification scope.
- ZIP and manifest are also copied, without overwriting, to
  `T:\GODOT\PROJECTS\github-gameoff-2026\builds\`.
- Includes main screen/confirmed five-person credits, online asset/font credits,
  current Ker dialogue (without "It's the first page"), bottom pipe-separated
  controls, lowered village/forest actors, CC0 terrain/VFX, Space fire/R shuffle
  and Arthur/Scar 600/800 HP. Battle positions remain unchanged.
- All **17 suites pass from the fresh snapshot**. Clean import/export pass with no
  warnings/errors; native startup of the actual exported PCK passes. Known
  accelerated world/main-screen ObjectDB cleanup warnings are recorded in the
  manifest; passing suites are not a claim of universally clean exit logs.
- **13 files**, including nine runtime companions at ZIP root plus `CREDITS.md`,
  Godot license/engine-generated notices and the original Kenney CC0 license.
  ZIP CRC/root-layout checks pass and both copied ZIP hashes match. All 124 handoff
  files, 20 selected online originals/derivatives and three earlier ZIPs rehash
  unchanged.
- **No browser gameplay verification was performed for this package.** Native
  PCK startup does not exercise WebAssembly or browser behavior. Hosted iframe,
  platform/focus matrix, full current-browser playthrough, human balance/audio
  and final overall redistribution approval remain release checks. Nothing was
  uploaded or published.

## Earlier native milestones and historical export records

The following records predate the package above and retain their original scope.

**Latest native main-screen/credits revision:** startup now uses Play/Credits and
desktop Quit (hidden on Web). Credits use the user's exact five-person ordered
roster/roles, actual online tile/VFX/font source/license links and Godot MIT; see
[`CREDITS.md`](../../CREDITS.md). Play retains the current game, original music/mute
and Ker opening minus only the user-removed "It's the first page" line. All
seventeen suites and four normal-speed rendered menu/world/flow checks pass.
Clean import and single-threaded Compatibility export at `builds/qa/main-screen/web/`
pass without warnings/errors. No current Web interaction/link-launch sign-off or
new ZIP/publication is claimed; prior archives remain unchanged. See
[main-screen evidence](../plans/main-screen.md).

**Latest native layout/placement revision:** dialogue controls move to a bottom
footer, dialogue and fight control groups use pipes, and village/forest actors
and entry/return positions are one 50px ground tile lower. Battle positions are
unchanged. All sixteen headless suites and four normal-speed rendered suites
pass; clean import/single-threaded Web export at `builds/qa/dialogue-alignment/web/`
passes without warnings/errors. No new distributable ZIP/publication or Web
gameplay/visual approval. See [layout and placement evidence](../plans/dialogue-footer.md).

**Latest native control/readability revision:** Space fires (replacing X), R
manually shuffles, Arthur has **600 HP** and Scar stays **800 HP**. The compact
HUD removes the coaching panel and permanent card descriptions, repeated warning
instructions and idle slogans; spell descriptions remain on hover. Earlier ZIPs
below retain their recorded old controls/health/text. Current contract:
[controls and readability](../plans/combat-readability.md).
All sixteen suites and rendered native world/fight/tooltip checks pass. Final
clean import and single-threaded Compatibility export at
`builds/qa/combat-readability/web/` pass without warnings/errors. This export was
not packaged/published or used for a current browser gameplay/visual sign-off.

**Earlier arena polish milestone:** source includes CC0 Kenney floor tiles,
kurohina sparks, CptDrunkBear explosions and **800-HP Scar** (Arthur was 200).
All sixteen headless suites and native rendered combat/flow/VFX checks pass;
scripted full-kit about 17–19s, weapon-only about 74s/80 HP remaining. See the
[polish evidence](../plans/combat-polish.md) for limits and provenance.
A clean Godot 4.7.2 single-threaded Compatibility export was verified locally at
`builds/qa/combat-polish/web/`. HTTP startup loaded the runtime/canvas without
isolation headers or console warnings/errors. The desktop browser tab was hidden,
so screenshots/current Web gameplay were not verified. No new release ZIP or
publication was made; all three historical ZIPs rehash unchanged. The package
recorded below does **not** contain this polish, control revision or Ker correction.

**Earlier native control revision:** used WASD/arrows, Q/C spells,
and X weapon (Space shuffle / Esc pause). The recorded `9cb1a3e` ZIP below still
uses its original arrows / Q/W / E controls. It was not rebuilt or overwritten by
the control-only change; its export evidence remains tied to that source.

**Later native dialogue correction:** current source now opens with the complete
supplied Ker verse and a visible Ker actor, replacing yesterday's placeholder.
Fourteen headless suites and three normal-speed rendered world journeys verify
the exact source, eleven compact pages, touch/typewriter and encounter flow.
The old ZIP still has its original opening; no Web re-export is claimed here.

Runtime source: **`9cb1a3e75708988799d597ad3fd3510f3499cd95`**, on
`feature/realtime-scar`, following the rejection of custom row Shift. Current
contract: [reference combat](../plans/reference-combat.md). No legacy gameplay
mode remains; the previous package records below are retained only as history.

- Package: **`builds/SHIFT-reference-scar-9cb1a3e-html5.zip`**, **18,396,713 bytes**.
- SHA-256: `cc208187d2dbd5421e82fb6b68a258cbf8eddd5f099d8a3143ede208479e7adc`.
- Manifest: `builds/SHIFT-reference-scar-9cb1a3e-html5.build.json`.
- Matching Godot 4.7.2 single-threaded Compatibility export has no log warnings/
  errors. Nine runtime companions are at ZIP root; CRCs pass. ZIP/manifest copied
  without overwriting to `T:\GODOT\PROJECTS\github-gameoff-2026\builds\`.
- All **124 handoff files / 8,661,925 bytes** rehashed unchanged. Both `demoV1.zip`
  and `SHIFT-realtime-scar-1d37368-html5.zip` still match their historical hashes.
- **13 headless suites pass**. The two accelerated world suites retain four
  ObjectDB leaks at exit; do not call those logs clean. Two normal-speed rendered
  journeys pass: production-default victory/retry/defeat and actual village/forest
  handoff/coaching/physical input/pause/focus/retry/return/replay. Final scripted
  native fight: **37.97 seconds, 39 casts, six shuffles**. This is not a human
  balance or newcomer-comprehension result.
- Separate standards/specification reviews against `2768d90` resolved an ignored
  terrain flag, bomb occupancy, breaking Scar's tile without leaving, frozen-shot
  collisions and invalid attack shapes; regressions were red then green. Both
  follow-up reviews report no actionable findings.
- Actual final-export Chromium HTTP smoke, without isolation headers: village/
  forest/dialogue, Q/W hand/costs/power/shield, arrows/whole-board movement, E weapon,
  automatic/manual shuffle/charm, Esc, defeat, retry/reset and forest return pass.
  Final browser console has no warnings/errors. The first export exposed the
  exploration music button overlapping Scar's HP; the final source hides it during
  combat and restores it afterward, with a real-flow regression and visual check.
- A DOM-dispatched window `blur` event reaches the retained Web guard and pauses
  until explicit Resume. Tool tab switching did not reliably change document
  visibility, and canvas `blur()` did not emit a blur in that environment; **actual
  OS/tab visibility focus transitions remain a manual release check**, not a
  claimed result of that probe.
- No full replacement-browser victory was completed in this bounded smoke.
  Native victory/reset/defeat are verified separately. Hosted itch.io/platform
  matrix, independent human balance/audio, exit cleanup, rights/credits and
  publication remain open. Nothing was uploaded or published. Full village/
  economy/Raze/Ker content is not delivered by this ZIP.

The existing short Notion dashboard and all seven subpages now distinguish this
replacement from rejected gameplay history, planned chapter content and release
checks. The previous Discord audit was not rerun.

## Rejected realtime row-Shift slice · historical package

The realtime build is separate from the preserved legacy `builds/demoV1.zip`.
Historical package: `builds/SHIFT-realtime-scar-1d37368-html5.zip`, **18,378,694 bytes**,
SHA-256 `b71d9261fe812d443079c556cee8350237b4fdf1b8fbc4b14b1002daddf643ed`.
Source: clean feature-branch commit
`1d37368db91531cc68c68034f84fd6188a5ca6f5` (`feature/realtime-scar`).
Runtime files are in `builds/realtime-html5/`; the adjacent
`builds/SHIFT-realtime-scar-1d37368.build.json` records integrity and scope.
Build artifacts stay local/ignored; no upload or publication was performed.
The new ZIP and manifest were also copied, without overwriting existing files, to
`T:\GODOT\PROJECTS\github-gameoff-2026\builds\`. Runtime implementation remains on
`feature/realtime-scar`; the original `main` worktree/local input edit is preserved.

- Godot 4.7.2 Compatibility/single-threaded Web export passes; all nine runtime
  companions are at ZIP root and ZIP CRCs pass. Editor-generated `.import`
  sidecars are excluded from the archive.
- All **124 handoff files / 8,661,925 bytes** still match their stored SHA-256s.
- Ten headless scene suites pass. Accelerated (`--fixed-fps 60`) world suites can
  emit audio/ObjectDB cleanup warnings on exit; do not call those logs clean.
- Three normal-speed rendered journeys passed: exploration/dialogue/touch/floor,
  actual realtime handoff/coaching/pause/retry/return/replay, and production-default
  victory → retry → defeat. The scripted native fight took about **35 seconds**;
  that is not an independent human balance result.
- Actual Chromium HTTP playback passed without cross-origin isolation headers:
  village/forest traversal and Press E, centered dialogue/white controls, realtime
  movement and held fire, travelling shots, row Shift, pause, and retry. The final
  build passed initial canvas/window blur suspension, explicit Resume, a full
  victory (Arthur 6 HP / Scar 0), and forest victory aftermath. No browser console
  warnings/errors were reported for the final build.
- The blur check initially failed despite the native notification test. Native
  Window signals plus a lifecycle-managed JavaScriptBridge listener now cover
  browser canvas/window blur and hidden-document events. The native test covers
  the Window seam; the separate browser probe covers actual DOM blur. Returning
  focus never resumes automatically.
- Separate standards/specification reviews against `cd0f262` resolved invalid
  encounter propagation/projectile validation, HP-label pixel sizing, a blocked
  movement-release defect, and optional HUD tree coupling. Follow-up reviews,
  including the Web focus change, report no outstanding required findings.

Still open: hosted itch.io iframe, release-candidate retry/defeat and browser matrix,
independent newcomer/balance/audio-quality testing, exit audio cleanup, final
credits/redistribution permission, and authorized publication/submission. Neither
the full Abandoned Village nor Raze/Ker/shop systems are delivered by this ZIP.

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

## Legacy package verification and limits

Delivered archive: `builds/SHIFT-demo-html5.zip` (18,383,780 bytes), built from
clean pushed source commit `db645aa85bbed3eb53730e03ca1e286ea0c43adb`.
The archive was subsequently observed locally as `builds/demoV1.zip`; preserve it.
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
