# itch.io HTML5 demo

Requested target: browser-playable ZIP, not a Windows download. Building a package
does not authorize uploading or publishing it to itch.io.

## Current CavePave audio and interaction update · December 1

- **ZIP:** `builds/CavePave-2026-12-01-html5.zip` — **40,093,914 bytes**.
- **SHA-256:** `0369a9a92ad16f2e8fe65bd8d63c89072099b28c6ae81ec445da12a35a4fb69a`.
- **Manifest:** `builds/CavePave-2026-12-01-html5.build.json`.
- Includes merged PR #4's authored layout and the scene-owned Scar/Haze/Thrantis
  placements, all 24 updated audio imports and matching runtime routes, safe
  puddles with player-contact ripples, J/K spells, L fire and Space/R shuffle.
  START breathes between 0.9× and 1.1× without a focus rectangle. Ker and all three
  enemies have solid foot-level collision; E interactions remain reachable.
- The boat/VN opening, smooth camera and confirmed doorway fix remain intact.
  Original terrain, artwork, fences, props and character positions are preserved.
  Enemy-specific movesets and mandatory victory gates are not implemented.
- **Validation:** clean isolated import and Web export; **34/35 source Godot
  suites** and **15/16 native exported-PCK rendered checks** pass. The only Godot
  failure in each set is the recorded inherited navigation-component assertion.
  Snapshot Python results: **12 passed, 3 known layout failures, 10 deliberate
  catalogue-only skips**. The catalogue's stale local asset-hash check is not run
  in the isolated snapshot, which has no generated catalogue. No new failures
  were accepted or silently converted into passes.
- ZIP CRC, required credits/licenses, flat itch.io upload layout and SHA-256 are
  verified. All 1,325 runtime source files match the checked working-tree snapshot,
  based on `a02199a` before the source commit. The November 30 v2 ZIP retains its
  original size and hash; earlier deliveries are not overwritten.
- QA: `builds/CavePave-2026-12-01-html5-qa/`. Native PCK checks are not a full
  WebAssembly/hosted-iframe playtest or human audio/balance approval. Accelerated
  ObjectDB/resource-at-exit warnings remain in the logs.
- The archive and generated manifest stay local under `/builds/`, as specified by
  `.gitignore`; no itch.io upload, publication or Git release was performed.

```sh
python tools/build_playable_demo.py --name CavePave-2026-12-01-html5 --allow-pr3-baseline
```

Choose a different name to reproduce without overwriting this delivery.

## Previous CavePave doorway collision fix · November 30, v2

- **ZIP:** `builds/CavePave-2026-11-30-html5-v2.zip` — **30,131,205 bytes**.
- **SHA-256:** `22bb9d70da909bad11c66bb8957b2a75b1b9c47c376093124ade7ea5349bcaab`.
- **Manifest:** `builds/CavePave-2026-11-30-html5-v2.build.json`.
- Includes the confirmed Depths/Village doorway fix. Arthur's footprint previously
  snagged the square solid-boundary corner near the opening's upper edge. Small
  collision-only bevels in the cloned runtime TileSet let native sliding clear the
  lip, without teleporting, repainting the authored scenes or changing the camera.
- The user confirmed the local sticking was gone. Both walking and running,
  both directions, all doorway rows and off-centre upper/lower approaches pass;
  source boundary collision data and solid walls outside the opening remain intact.
- **Validation:** clean isolated import and Web export; **31/32 source Godot suites**
  and **13/14 native exported-PCK rendered checks** pass. The only Godot failure in
  each set is the separately recorded, accepted PR #3 navigation-graph assertion.
  Snapshot Python results remain **8 passed, 3 known PR #3 failures, 10 deliberate
  catalogue-only skips**. No new failures were accepted.
- All prior boat/VN, camera and single-Haze maze changes remain included. The visual
  black-framing/cave-mouth proposal is **not applied**. Original artwork, authored
  TileMap payloads, props, dialogue and credits are unchanged.
- ZIP CRC/root layout, licenses and runtime-source fingerprint match are verified.
  Previous archives remain intact. QA: `builds/CavePave-2026-11-30-html5-v2-qa/`
  and `builds/qa-depths-village-2026-11-30/`.
- Native PCK rendering is not a full WebAssembly/hosted-iframe gameplay test.
  Accelerated resource/ObjectDB teardown warnings remain in the logs. No itch.io
  upload or publication was performed; this is a local archive with source pushed
  separately, built from the working tree based on `ca3b9ab` before its source commit.

```sh
python tools/build_playable_demo.py --name CavePave-2026-11-30-html5-v2 --allow-pr3-baseline
```

Choose a new name when reproducing the build; existing deliveries are never overwritten.

## Previous CavePave boat, camera and maze update · November 30

- **ZIP:** `builds/CavePave-2026-11-30-html5.zip` — **30,129,602 bytes**.
- **SHA-256:** `8111023468acd38b7efa136ec120f6ef27a904c24a8aedb513686073824b9a7b`.
- **Manifest:** `builds/CavePave-2026-11-30-html5.build.json`.
- Arthur and Ker open beside the boat with large bottom-anchored talking sprites,
  active-speaker highlighting and supplied expressions behind the opaque text box.
- The camera keeps a consistent exploration scale and loose whole-world frame;
  scene-edge clamps and automatic zoom-to-fit are removed. Dialogue pans/returns
  and menu suspension remain smooth. The former grove snap has a regression test.
- Haze appears once, in Wheat Maze's western entrance corridor at local
  `(165, 1025)`. Shore, cavern and grove copies/triggers are removed. Scar stays
  in Fluttering Grove and Thrantis in Sunken Chambers. Encounters remain repeatable.
- **Validation:** clean isolated import and Web export; **30/31 Godot suites**
  pass, with the accepted PR #3 navigation-graph failure recorded separately;
  **12/13 native exported-PCK rendered checks** pass, with the same graph failure.
  New boat, camera, Haze-placement and menu-resume checks all pass. Haze's rendered
  visibility is **4030/4034** reference sprite pixels, with actual-input approach
  and the correct dialogue/battle/return verified.
- Local Python checks: **18/21 pass**, retaining the three PR #3 authoring snapshot
  failures. The isolated snapshot reports **8 passed, 3 known failures, 10 deliberate
  catalogue-only skips**. `--allow-pr3-baseline` is explicit opt-in; known failures
  remain nonzero results in the manifest, not green passes. Other failures block.
- ZIP CRC/root layout, source fingerprint, credits/licenses, all 506 original PNG
  bytes and all seven TileMap payloads are checked. Previous builds remain intact.
- Browser startup smoke test over local HTTP loaded JS/WASM/PCK, removed the loader,
  used the `CavePave` title and emitted no console warnings/errors. A browser screenshot
  was unavailable because the desktop tab was not visible; this is not a full browser,
  hosted iframe, human audio or balance playtest. The test tab/server were closed.
- QA: `builds/CavePave-2026-11-30-html5-qa/` and
  `builds/qa-haze-maze-2026-11-30/`. Known accelerated teardown warnings remain logged.
- The archive captures the working tree based on `eb054cb` before its source commit;
  source is pushed separately. Builds are ignored local outputs, not Git binaries.
  No itch.io upload or publication was performed.

Reproduce the local build while explicitly retaining the accepted baseline:

```sh
python tools/build_playable_demo.py --name CavePave-2026-11-30-html5 --allow-pr3-baseline
```

Choose a new `--name` if that archive/folder already exists; the builder refuses
to overwrite prior deliveries. Omitting `--allow-pr3-baseline` retains strict gates.

## Previous CavePave playtest fixes · November 28, v2

- **ZIP:** `builds/CavePave-2026-11-28-html5-v2.zip` — **30,121,185 bytes**.
- **SHA-256:** `804daacfa5069551c160185c3277216e70bc2d5fab57b9c177bc26e3fa03f362`.
- **Manifest:** `builds/CavePave-2026-11-28-html5-v2.build.json`.
- Wheat maze/field sprites now have full snapped 50×50 solid wall footprints,
  replacing 46×22 root-only colliders. Artist pixels/positions are unchanged;
  physical run/hop collisions and routes through the maze are verified.
- Runtime camera limits use actual area Ground extents and nearby connected
  neighbours, fitting their common height and zooming for narrow maze/field areas.
  Shoreline outer void and top/bottom maze overscan no longer fill the screen.
  Original cave silhouette darkness is intentional and is not filled with terrain.
- Removed the procedural cyan/white slash arc. One ink-centred artist sword,
  dagger or mantis animation now fits the attack region; redundant generic casting
  sparks are omitted where sword/gun-poof art exists. Gameplay hit timing is
  unchanged. Telegraphs/support/blast cues lacking supplied equivalents remain.
- Separate shaders: puddles use softened mauve inner rims and sparse slow circular
  ripples; shoreline uses directional waves and pale edge foam/backwash. A runtime
  world-cell mask prevents false puddle rims on atlas seams. Dry terrain, alpha,
  hazard pixels and original asset bytes remain unchanged; clocks freeze normally.
- **Validation:** fresh import/export; **28/28** Godot regression suites;
  **9/9** native exported-PCK rendered suites; **11** active snapshot Python checks
  plus ten deliberate catalogue-only skips; all **21** local Python checks pass
  after catalogue regeneration (332/332 loose source files covered). ZIP CRC/root
  layout, SHA-256, credits/licenses and runtime-source match pass. Known accelerated
  resource/ObjectDB teardown warnings remain recorded; native rendering is not a
  full WebAssembly/itch.io iframe/human balance playtest.
- QA: `builds/CavePave-2026-11-28-html5-v2-qa/` and `builds/qa-cavepave-refinement/`.
  Water-style preview: `builds/qa-cavepave-refinement/water-styles-v2.gif`.
- Local Chromium startup recheck passes with `CavePave` title, removed loading
  overlay, no cross-origin isolation and no console warnings/errors. The desktop
  window was not visible for a fresh browser screenshot, so no additional browser
  visual/gameplay verification is claimed. Test tab/server were closed.
- All earlier archives remain unchanged. The package was built before the source
  commit; its manifest retains that exact working-tree snapshot and base commit.
  Source is versioned separately from ignored local build outputs. No itch.io
  upload or publication was performed.

## Previous CavePave fully stitched demo · November 28, before playtest fixes

- **ZIP:** `builds/CavePave-2026-11-28-html5.zip` — **30,118,128 bytes**.
- **SHA-256:** `7f2a73f4306b1bdf61d0b94776f5d32cd82b9dfa88f5b639a20b84b6cf918359`.
- **Manifest:** `builds/CavePave-2026-11-28-html5.build.json`.
- Built from an isolated snapshot of the uncommitted working tree based on
  `045c1f22dee80d49e58a026bb9bc322c393b047b`, with Godot 4.7.2 stable,
  Compatibility rendering and the single-threaded Web preset. No commit/push,
  itch.io upload or publication was performed. Prior packages remain unchanged.
- Implements the approved full-level stitching: seven individual editable scenes,
  compacted cavern/depths chambers and shoreline/outdoor vertical alignment.
  All 394 original props, 64 transformed terrain tiles, original pools/shoreline
  artwork and approved Ker dialogue remain. Only declared black/leaf spacer cells
  are removed; ten minimal doorway cells ensure safe routes around real hazards.
- Imports all 26 newly supplied PNGs unchanged: Arthur's six-frame taser plus
  dagger, gun poof, mantis, sword and taze effects. Gameplay shot/hit/windup timing
  remains independent of animation playback. Existing artist/third-party credits
  and prior resources are preserved.
- Purple cavern/depths puddles larger than two connected terrain tiles are lethal
  on entering the actual purple pixels, including during a hop. A death popup
  freezes exploration; Retry restores last safe ground and gates held controls.
  Shoreline water remains solid. New puddle/shoreline shaders add subtle ripples,
  shimmer and sand-edge foam without changing dry terrain, alpha or collisions.
- **Validation:** fresh import and Web export without warnings/errors; **27/27**
  headless Godot suites; **8/8** native exported-PCK rendered suites; **11** active
  snapshot terrain/delivery Python checks (nine catalogue-only skips). All **20**
  local Python checks pass after catalogue regeneration, covering 332/332 loose
  animation-source files. Root ZIP layout, required licenses, CRC, SHA-256 and exact
  runtime-source match pass. Known accelerated ObjectDB teardown warnings remain.
- **Browser smoke:** local Chromium HTTP startup without cross-origin isolation
  headers, CavePave page title, START, approved Ker dialogue, visible exploration
  and keyboard movement; no console warnings/errors. Full browser combat, puddle
  death/shaders, itch.io iframe, browser matrix and human audio/balance sign-off
  remain unverified. Test tab and temporary local HTTP server were closed.
- **QA:** `builds/CavePave-2026-11-28-html5-qa/`; actual full-level render and water
  previews at `builds/qa-cavepave-update/world-preview/`. Earlier walkthrough movies
  predate full stitching and are historical, not current-layout evidence.

## Previous CavePave outdoor-stitched demo

- **ZIP:** `builds/CavePave-stitched-world-2026-11-27-html5.zip` — **30,061,569 bytes**.
- **SHA-256:** `110085f2e357952d3464537ba59a2bec65ffcdc49140c81a25791ec4d8b53985`.
- **Manifest:** `builds/CavePave-stitched-world-2026-11-27-html5.build.json`
  records exact runtime/snapshot/export hashes and checks. Built from `045c1f2`
  plus the local connected-world and stitching work; not committed or pushed.
- Removes the outdoor layout gutters rather than retaining black strips with
  narrow crossings. Village/grove chunks meet edge-to-edge; wheat areas follow
  the compacted layout. All seven areas remain individually editable scenes.
  Props, collisions, markers and scene origins translate with their chunks;
  artwork, sprite scale/rotation/flip, approved dialogue and combat are unchanged.
- Five spacer columns and three village spacer rows are removed. Only 53 plain
  leaf-filler cells inside those editor gutters are trimmed. All 394 source props
  and 64 transformed terrain tiles remain; cave/shore geometry and real hazards
  are preserved. Thirty remaining doorway/bridge cells connect other sections.
- **24/24 regression suites, 7/7 snapshot authoring checks and 5/5 actual exported-PCK
  rendered checks pass.** All 16 local Python checks (seven layout, nine catalogue)
  pass. Fresh isolated import/export has no warnings/errors or metadata changes.
- ZIP CRC/root layout, file hashes, credits and license notices pass. Logs/captures:
  `builds/CavePave-stitched-world-2026-11-27-html5-qa/`. Overview:
  `builds/qa-stitched-world/captures/village-stitched.png`.
- Known accelerated native teardown warnings remain recorded. Native packed
  checks are not a full browser/WebAssembly/hosted-iframe playthrough or human
  audio/balance/redistribution sign-off. No upload/publication occurred.
  Earlier ZIPs and previews are preserved; the earlier walkthrough GIF/MP4
  predates this stitching fix and still shows the old gutters.

## Previous CavePave connected-world demo · before layout stitching

- **ZIP:** `builds/CavePave-connected-world-2026-11-27-html5-v3.zip` — **30,062,025 bytes**.
- **SHA-256:** `4c3ed99f539fdaf9cc8a24828d8ed61cf6e340611a9346e8f98e162499a28b5c`.
- **Manifest:** `builds/CavePave-connected-world-2026-11-27-html5-v3.build.json`
  records exact runtime hashes, isolated source snapshot, base commit, checks and
  exported-file hashes. Based on `045c1f2` plus the local connected-world work;
  this work has not been committed, pushed or published.
- START now opens one continuous world assembled from **seven separately editable
  area scenes**: village, grove, shoreline, cavern, depths, wheat maze and field.
  Walk between areas without E gates, teleports or camera resets. Area music and
  ambience follow the current area; identical tracks continue across outdoor joins.
- Keeps all 394 source props, including eight rotated cave props, and all 64
  transformed terrain tiles. Forty door/bridge tiles connect the separated floor
  sections. Original PNGs and `scenes/level_design.tscn` remain unchanged.
  The unused reference scene is excluded from the runtime export because its
  out-of-range atlas entries are not valid runtime resources.
- Native water/pool/void/prop collisions, full house footprints and safe-position
  recovery prevent hidden-area traps. Menu, shaders, approved Ker dialogue,
  existing combat, opponent presentation and exact-position battle returns remain.
- Fresh isolated Godot 4.7.2 import and single-threaded Compatibility Web export
  complete without warnings/errors or import metadata changes.
  **24/24 headless regression suites and 5/5 layout-authoring checks pass.**
  All nine catalogue Python checks also pass locally, outside the build snapshot.
- **5/5 rendered suites pass against the actual exported PCK**: main screen/Ker,
  legacy dialogue/tree occlusion, foliage shaders, legacy house bounds and the
  production connected-world round trip, collisions, recovery, visible Arthur
  pixels, area audio, combat returns and menu/shader suspension. The long world
  check uses fixed simulation time, V-Sync disabled and a 240-second timeout;
  it is not a real-time human playtest.
- ZIP CRC/root layout and included license/credit notices pass. The catalogue,
  tests, authoring tools and raw reference scene are not shipped in the game.
- Logs/captures: `builds/CavePave-connected-world-2026-11-27-html5-v3-qa/`.
  Known accelerated native ObjectDB/resource teardown warnings remain recorded.
  Native exported-PCK checks do not replace a full browser/WebAssembly/hosted-iframe
  playthrough, human audio/balance checks or final redistribution approval.
- The earlier connected-world attempts remain diagnostic outputs only: the first
  export caught the raw reference atlas errors, and the second exceeded the old
  90-second rendered traversal timeout. Use the verified **v3** ZIP above.
  Earlier playable demo ZIPs/manifests remain unchanged. No itch.io upload.

## Previous CavePave playable demo · house fix

- **ZIP:** `builds/CavePave-playable-demo-2026-11-26-html5-v2.zip` — **29,645,532 bytes**.
- **SHA-256:** `cf6f80ada5230a6241a148d3cebcc7a4f423029a596be14a28bad26f45c89a81`.
- **Manifest:** `builds/CavePave-playable-demo-2026-11-26-html5-v2.build.json`
  records exact runtime hashes, isolated snapshot, base commit, test commands/results
  and exported-file hashes. Built from `d6f8c9f` plus the house-boundary fix,
  captured before committing. The build process did not commit, push or publish.
- Fixes Arthur disappearing and getting trapped behind the village houses:
  `TownBoundary` blocks the opaque northern setpiece, and village movement starts
  at Y=430. Bounds clamping recovers invalid hidden positions onto visible ground.
  Restart the old running game or load this new package to apply the fix.
- Preserves original artist assets, approved Ker dialogue, existing combat,
  five-room traversal, **46 leaves per outdoor room** and opaque dialogue backing.
- Fresh isolated Godot 4.7.2 import and single-threaded Compatibility Web export
  complete without warnings/errors, with no import metadata changes.
  **23/23 headless regression suites pass.** Four additional rendered suites pass
  against the **actual exported PCK**: main menu/credits/Ker startup,
  dialogue/tree occlusion, foliage GPU motion/pause/alpha and house boundaries.
  The house suite covers eleven approach routes, hidden-position recovery,
  walking away, run/hop boundaries, valid spawns and visible rendered pixels.
- ZIP CRC/root layout pass; credits, Godot MIT and original Kenney notices remain
  included. The catalogue, tests and authoring tools are not shipped in the game.
- Logs/captures: `builds/CavePave-playable-demo-2026-11-26-html5-v2-qa/`.
  Known accelerated native ObjectDB/resource teardown warnings remain recorded.
  Native exported-PCK checks are not a full WebAssembly/hosted-iframe playthrough;
  human audio/balance and final redistribution approval remain separate checks.
- Rebuild without overwriting an existing package:
  `python tools/build_playable_demo.py --name CavePave-playable-demo-2026-11-26-html5-v3`.
  Previous ZIPs/manifests remain unchanged. Nothing has been uploaded to itch.io.

## Previous CavePave playable demo · before house fix

- **ZIP:** `builds/CavePave-playable-demo-2026-11-26-html5.zip` — **29,645,429 bytes**.
- **SHA-256:** `8a458d1e840c7827cf2ed7156eb4a29a5ece0de60a94137f5fe80e29339984b6`.
- **Manifest:** `builds/CavePave-playable-demo-2026-11-26-html5.build.json` records
  the exact source/runtime hashes, isolated source snapshot, base commit, test
  commands/results and exported-file hashes. This includes the current uncommitted
  game work; no commit, push or publication was performed.
- Keeps current artist animations for later replacement. Includes all five rooms,
  current combat, leaf shaders, **46 leaves per outdoor room**, and the full-width
  opaque dialogue backing that prevents foreground trees showing through the dock.
- Fresh isolated Godot 4.7.2 import and single-threaded Compatibility Web export
  complete without warnings/errors. Import makes no source metadata changes.
  **22/22 regression suites pass from the snapshot.** Three additional rendered
  suites run against the **actual exported PCK**: main menu/credits/Ker startup,
  dialogue/tree occlusion and foliage GPU motion/pause/alpha checks.
- ZIP CRC/root layout pass. Thirteen root files include the nine runtime companions,
  credits, Godot MIT notice, original Kenney license and launch/control instructions.
  The animation review catalogue, tests and authoring tools are not shipped in the game.
- Logs/captures: `builds/CavePave-playable-demo-2026-11-26-html5-qa/`.
  Known accelerated native ObjectDB/resource teardown warnings remain recorded.
  Exported-PCK checks are native, not a full WebAssembly/hosted-iframe playthrough;
  human audio/balance and final redistribution approval remain separate checks.
- Rebuild without overwriting an existing package:
  `python tools/build_playable_demo.py --name CavePave-playable-demo-2026-11-26-html5-v2`.
  Earlier ZIPs/manifests are preserved. Nothing has been uploaded to itch.io.

## Previous CavePave leaf shader preview

- **ZIP:** `builds/CavePave-leaf-shader-preview-2026-11-26-html5.zip` — **29,644,681 bytes**.
- **SHA-256:** `3950c419e64f6f2b42c281f7019447b7481a89f61a20fad24257fe1ef39eecdb`.
- Matching `.build.json` records the current uncommitted runtime sources, including
  `shaders/`, and **21 passing headless suites**. Web export has no warnings/errors;
  ZIP CRC and root layout pass. The previous world-preview ZIP remains unchanged.
- Adds independently timed canopy sway/dappled light, fixed roots/trunks,
  tumbling leaves and the supplied leaf shadows. Menus, hidden rooms and paused
  combat freeze the shader clocks. Active battle scenery animates separately.
- Actual Compatibility GPU tests verify changing canopy pixels, byte-identical
  stationary trunk/root pixels and correct faded alpha. Real-game eight-second
  village/grove recordings: `builds/CavePave-leaf-shaders.mp4` / `.gif`.
- Logs: `builds/foliage-test-logs/`. Known headless/native shutdown resource warnings
  remain; no new browser gameplay, human audio/balance or hosted iframe sign-off.
  No upload/publication or final asset redistribution approval.

## Previous CavePave world preview

- **ZIP:** `builds/CavePave-world-preview-2026-11-26-html5.zip` — **29,641,759 bytes**.
- **SHA-256:** `268f84c6664ea4c69da79ef12f9bf6ec730d2827bec9c0bcf915bcf88a3ddd6a`.
- **Manifest:** `builds/CavePave-world-preview-2026-11-26-html5.build.json` records
  the exact runtime-file hashes, source fingerprint, base commit and test results.
  This preview is built from the current **uncommitted working tree**, not a clean
  Git snapshot. It contains both the spatial-spell work and November 26 scene work.
- Original title layers/START/gear, five connected native rooms, camera follow,
  leaf/mote effects, updated Arthur/Ker, Haze/Thrantis presentation, speaker portraits,
  entry banners, biome terrain/music/ambience and movement-driven footstep/combat SFX.
  Haze and Thrantis reuse the existing encounter mechanics, not distinct new boss AI.
- Matching Godot 4.7.2 single-threaded Compatibility Web export completes without
  warnings/errors. ZIP CRC/root layout and all 300 handoff manifest hashes pass.
  Credits, Godot MIT and original Kenney license notices are included at ZIP root.
- **20/20 headless suites pass**, including a full five-room actual-input round
  trip and battle returns. Native rendered room/menu checks and normal-speed
  spell-only Scar victory/retry/defeat pass (18.23s, 22 casts, three shuffles,
  zero weapon shots). Captures: `builds/cavepave-captures/`.
- The final export starts over localhost in the in-app browser, creates a live
  1000×700 canvas and reports no console warnings/errors. Browser screenshots
  could not be obtained because the desktop tab was not visible; this is a startup
  smoke check, not a Web gameplay, hosted iframe or actual OS-focus sign-off.
- Accelerated native tests/PCK teardown retain ObjectDB/resource-in-use warnings;
  logs remain in `builds/cavepave-test-logs/`. No human audio/balance or final asset
  redistribution approval is implied. **Nothing was uploaded or published.**

## Previous menu resume HTML5 package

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
python tools/build_playable_demo.py --name CavePave-YYYY-MM-DD-html5
```

Use a new build name each time. The builder takes an isolated snapshot of the
current working tree (including intended uncommitted runtime work), imports,
tests and exports it, adds credits/licenses and verifies ZIP CRC/root files.
Its sidecar records the base commit, exact runtime hashes, checks and checksum.
It refuses to overwrite an earlier package and performs no commit or publication.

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
