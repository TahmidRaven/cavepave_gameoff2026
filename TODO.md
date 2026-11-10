# Scar demo

Specification: [Arthur versus Scar demonstration](docs/plans/scar-demo.md).
Review baseline: `b3562e3b20d111f9a8d4af880e7bafad0f5b45cc`.

- [x] DEMO-01 Imported all 124 source files unchanged, added Arthur ranged and Scar clips, and restored numeric review order. Verified the source manifest and passed `test_demo_assets.gd`, `test_animation_imports.gd`, and `test_arthur_controller.gd` under Godot 4.7.2.
- [x] DEMO-02 Implemented and passed the battle-command suite: movement, Claim, wrapping Shift, fixed warnings, attacks, victory/defeat, invalid actions, snapshots, and complete reset.
- [x] DEMO-03 Created reusable village/forest/battle scenes with supplied art. Rendered 1280 × 720 captures checked for dialogue transparency, HUD readability, previews, and outcomes.
- [x] DEMO-04 Passed the real village → forest → dialogue → battle → defeat/retry → return → replay/victory journey, including physical keyboard input and mode gating.
- [x] DEMO-05 Supplied title/demo music plays and loops with a button/M mute toggle. Controls/help and frame-synchronized firing feedback are integrated; no audio was generated.
- [x] DEMO-06 Clean Godot 4.7.2 import and all five suites passed after final polish. Normal-speed rendered journey checked, including firing and in-motion wrapping. Separate reviews: no standards breaches; one low-risk duplicated HP source fixed and re-reviewed; specification review had no findings.
- [x] DEMO-07 Updated the short Notion dashboard and all seven existing subpages, preserving historical research. Asset, mechanic, and review milestones pushed as TahmidRaven (`84c07f4`, `653abb2`, `93a0f3b`).
- [x] DEMO-08 Reserved a separate 240-pixel lower dialogue dock beneath the unchanged 1280 × 720 playfield. Village/Scar dialogue and battle captures checked at 1280 × 960; all five suites pass, including the rendered encounter journey. Clipped ground tiles to their declared bounds so scenery cannot spill into the dock.
- [x] DEMO-09 Imported m5x7 unchanged with a SHA-256 record, applied it throughout dialogue/HUD/buttons/board at native-grid sizes, and documented upstream CC0 evidence plus local-file verification limits. Clean import, all five suites, and rendered font/layout checks pass; font and dialogue-spacing changes are included in the progress commit.
- [x] DEMO-10 Reduced the dialogue/road strip to 144 pixels with translucent compact text, E-only keyboard advance, and a touch Continue button. Replaced white text with #A1B2EA; m5x7 remains applied. Clean import, all five headless suites, and rendered touch reveal/advance/close checks pass. Saved changes, closed the older preview, and relaunched the current game.
- [x] DEMO-11 Added skippable movement/attack/Move + Shift practice with gold targets and separate guidance; original dialogue wording is preserved. Clean import, six suites, and both rendered journeys pass, including pointer skip, queued skip during animation, retry, abandonment/re-entry, and complete real-fight reset. Standards review: two minor maintainability findings fixed and re-reviewed; specification review: no findings. Saved and ready to play.
- [x] DEMO-12 Implemented Attack/Shift/Wait only, single-Shift two-column escapes, non-mutating Safe/damage previews with explicit confirmation/cancel, and coaching inside the live encounter. Supersedes DEMO-11's separate practice. HP/damage and Arthur's dialogue stay unchanged; the Field notes controls line drops Claim. Clean import, eight suites, and three rendered checks pass. Separate standards/specification reviews: no required findings; shared test-input helpers are an optional improvement. Code saved in `62f04f0`; updated the short Notion dashboard, Mechanics, Progression, and Requirements without replacing history or the seven subpages. Closed the verified older game gracefully and relaunched the current build.

## Deferred

- [ ] Confirm final asset redistribution permissions and credits before release.
- [ ] Verify an export and run independent newcomer/balance/audio-quality playtests. Forced CLI exit and a normal desktop-window close both logged two audio-reference cleanup warnings; the latest eight-suite run and three explicitly torn-down rendered checks were clean. Investigate audio cleanup before release.
- [ ] Revisit the remaining team proposals only after the demonstration is ready.
