# Scar demo

Specification: [Arthur versus Scar demonstration](docs/plans/scar-demo.md).
Review baseline: `b3562e3b20d111f9a8d4af880e7bafad0f5b45cc`.

- [x] DEMO-01 Imported all 124 source files unchanged, added Arthur ranged and Scar clips, and restored numeric review order. Verified the source manifest and passed `test_demo_assets.gd`, `test_animation_imports.gd`, and `test_arthur_controller.gd` under Godot 4.7.2.
- [x] DEMO-02 Implemented and passed the battle-command suite: movement, Claim, wrapping Shift, fixed warnings, attacks, victory/defeat, invalid actions, snapshots, and complete reset.
- [x] DEMO-03 Created reusable village/forest/battle scenes with supplied art. Rendered 1280 × 720 captures checked for dialogue transparency, HUD readability, previews, and outcomes.
- [x] DEMO-04 Passed the real village → forest → dialogue → battle → defeat/retry → return → replay/victory journey, including physical keyboard input and mode gating.
- [x] DEMO-05 Supplied title/demo music plays and loops with a button/M mute toggle. Controls/help and frame-synchronized firing feedback are integrated; no audio was generated.
- [ ] DEMO-06 Rerun all regressions after final polish and address separate standards/specification reviews. Rendered journey already passes. (in progress)
- [ ] DEMO-07 Update the existing Notion dashboard/seven subpages and push verified milestones as TahmidRaven. (in progress)

## Deferred

- [ ] Confirm final asset redistribution permissions and credits before release.
- [ ] Revisit the remaining team proposals only after the demonstration is ready.
