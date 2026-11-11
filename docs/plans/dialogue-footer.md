# Bottom dialogue controls and pipe separators

Baseline `bac6c93`. User asks for dialogue controls at the bottom, pipes between
controls, and proper alignment; also pipe-separate the fight controls.

- Keep the 144px dialogue dock and its existing 124px translucent panel. A native
  full-width VBox owns speaker/header, centered conversation body and bottom footer.
  The speaker and footer controls share a left edge; desktop continuation shares
  the footer baseline, and the touch Continue button stays inside the panel.
- White exploration controls: `WASD / arrows move | Shift run | Space hop | E interact`.
  Fight controls: `WASD move | Q / C cast | Space fire | R shuffle | Esc pause`.
- Use m5x7 32px conversation text and 16px speaker/footer chrome. The touch button
  retains a 44px minimum target. Do not clip Ker's two-line pages or center the
  body within a leftover column offset by side actions.
- Preserve exact supplied dialogue/verse/pagination, E reveal/advance, touch
  continuation, control visibility, white control color, underlying village/forest
  floor, current combat rules/HP and original files/audio/archives.

## Verification

Geometry and exact-separator tests failed against the original header/side-column
layout, then passed with the native footer. Test actual panel/body/control bounds,
body center, shared edges/baselines, no overlap and touch layout; retain the full
Ker source/order/fit and actual exploration-to-combat flow. Run all sixteen suites,
normal-speed rendered dialogue/touch/Ker/fight checks, clean import/Web export and
separate standards/spec reviews. Prior Web packages remain historical.

## Added request: exploration characters one tile lower

The user explicitly selected **village and forest**, then confirmed **not the
fight scene**. One exploration ground tile is 50px (`demo_ground.gd`). Move Arthur,
village Ker, forest Scar and all entry/return markers down 50px in `demo.tscn`.
Translate the existing movement corridor by the same amount so movement does not
snap Arthur back upward; retain its width/height. Do not change base character
scenes, scenery, battle cell/visual placement, HP, rules or dialogue wording.
Regression checks cover actual movement, village/forest/re-entry spawn placement,
the translated corridor and unchanged battle spawns `(1,2)` / `(6,2)`.

## Observed verification

- All **16 Godot 4.7.2 headless suites pass**. Footer/pipe/center/edge/baseline
  assertions and actual exploration placement/zone-return checks went red before
  implementation, then green. Ker's complete supplied source/eleven pages and
  current physical Space/R/Q/C controls remain covered.
- Four normal-speed rendered suites pass: village/forest/dialogue/touch/floor,
  all Ker pages, actual battle handoff/pause/retry/return and combat HUD/tooltips.
  Final captures show lowered exploration actors, full-width centered dialogue,
  bottom pipe-separated controls, aligned continuation and contained touch UI.
  Logs/captures are local under ignored `builds/qa/dialogue-alignment/final/`.
- Separate standards/spec reviews against `bac6c93`: **no findings**. Scene
  geometry, native editable layout and unchanged battle placement were checked.
- Clean editor import and single-threaded Compatibility Web export pass without
  warnings/errors at `builds/qa/dialogue-alignment/web/`. No new Web gameplay or
  visual sign-off, package ZIP or publication is claimed. Prior exports stay
  unchanged. Accelerated world tests retain known cleanup warnings; all four
  normal-speed rendered suite logs are clean.
- Existing short Notion dashboard and all seven subpages are reconciled, keeping
  earlier evidence, planned chapter content and release work distinct.
