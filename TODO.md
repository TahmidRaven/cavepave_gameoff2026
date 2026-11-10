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

## Deferred

- [ ] Confirm final asset redistribution permissions and credits before release.
- [ ] Verify an export and run independent newcomer/balance/audio-quality playtests. Forced CLI startup/exit smoke loaded the main scene but logged two audio-reference cleanup warnings; the five-suite run and gracefully torn-down rendered journey were clean. Recheck normal exit on the release target.
- [ ] Revisit the remaining team proposals only after the demonstration is ready.
