# Arthur versus Scar demonstration

## Approval and review baseline

The user approved this contract in chat on November 10, 2026. The code-review baseline is `b3562e3b20d111f9a8d4af880e7bafad0f5b45cc`.

The authoritative handoff is `10thNov_jamAssets`. Use the supplied assets and existing music. The opponent is named **Scar**, not SC.Ar. This is a demonstration of a selected mechanic, not approval of every older Discord proposal or a complete jam chapter.

## Deliverable

- Organize and import all supplied character, environment, icon, and audio files with a provenance/hash manifest.
- Reuse the 23 matching Arthur base frames; add the 12 supplied ranged frames with a consistent ground anchor.
- Restore Arthur's review sequence to numeric order, preserving existing resource UIDs. Keep unrelated local input-serialization edits out of commits.
- Create reusable village, forest, Scar, and battle scenes. Preserve the old coastal prototype and its regression tests.
- Make the game start in a compact village approach, continue to the forest, and allow an interaction with Scar to start battle.
- Include reusable dialogue with a translucent box, readable speaker/text, typing, advance/skip, completion, and exploration/battle input gating. Demonstration dialogue is not final story canon.
- Play only supplied music. Do not synthesize new music, voices, or sound effects. Provide a music toggle.
- Provide victory, defeat, retry, and a safe return to exploration. A repeat interaction may replay the demonstration.
- Document controls, remaining limitations, validation results, and implementation progress in TODO.md and the existing Notion subpages.
- Commit and push verified milestones as TahmidRaven with simple descriptive messages and no AI attribution trailers.

## Combat contract

- A shared, configurable board defaults to six columns and three rows, initially split into two three-by-three territories.
- Arthur starts at column 1, row 1; Scar starts at column 4, row 1. Each actor occupies one cell.
- Arthur has 6 HP; Scar has 8 HP. Each successful attack deals 2 damage. These are prototype tuning values.
- Scar announces a warning before Arthur acts. There is no reaction timer.
- Arthur may move at most one orthogonal cell, or stay. Normal movement requires an unoccupied friendly tile.
- Arthur then chooses Attack, Claim, Shift, or Wait. Invalid commands change nothing and consume no allowance.
- Attack is one ranged attack against Scar when both actors share a row; intervening ownership does not block the shot.
- Claim converts one orthogonally adjacent, unoccupied enemy tile to Arthur's ownership. It costs the action, deals no damage, and makes that tile available for movement in a later round.
- Shift selects any row and moves it one cell left or right. Tiles, tile ownership, and actors travel together. The row wraps across the entire shared board. It costs the action but has no additional resource cost.
- Warnings remain fixed at their announced coordinates, even if Scar moves. Resolve simultaneous tile/actor movement without overlap or deletion.
- Wait consumes the action without changing the board.
- After Arthur's action, a surviving Scar resolves its previously announced warning against Arthur's resulting position.
- A lethal Arthur attack wins before Scar can retaliate. Defeat stops further commands.
- Scar alternates a single-column shot and a three-column barrage centered on Arthur's announced column; the neighboring columns wrap at board edges.
- Retry restores HP, tile IDs and ownership, positions, movement allowance, warning, round counter, presentation, and pending actions.

## Presentation and asset limitations

### Approved tutorial and UI follow-up

The user approved a short, skippable interactive practice sequence before the
Scar fight. Preserve the existing introduction, pre-battle, and aftermath dialogue
wording. Add guidance separately: step out of a warning, fire in the same row,
then use movement plus a row Shift to escape a wide barrage. Claim is an optional
tip, not a mandatory fourth lesson. Skipping or finishing starts the real fight
with a fully reset board/HP; practice cannot spend the real encounter's resources.
Offer a visible Skip tutorial control throughout practice and a Start fight
control on completion. Replays/retries need not repeat a tutorial already seen
in this session. Keep exploration input frozen during practice.

Keep the compact translucent dialogue over the road extension, E-only keyboard
advance, and a touch Continue button. Use the supplied m5x7 font; previously white
text is #A1B2EA. Test tutorial flow through the existing command/encounter seams.

- Preserve source pixels, alpha, numeric frame order, supplied duplicate frames, and all original files. Do not guess new animation partitions when the delivery has explicit action folders.
- Arthur base idle 0–4, melee preview 5–15, and walk 17–22 retain their existing partitions. Frame 16 remains available for review without inventing a new gameplay action.
- Scar's supplied folders define idle 0–1, prep 2–15, shoot 0–4, and walk 5–18.
- Animation rates are explicitly provisional and tunable because the handoff contains no authored timing.
- Use a simple light streak, hit flash, and disabled/fade presentation where projectile/impact/defeat art is absent. Do not claim those are supplied illustrations.
- Use supplied village ground/props and forest layers. Transparent source layers remain in the asset archive but need not be instantiated as visible scenery.
- No source license files were provided. Record attribution/provenance and outstanding redistribution confirmation; do not infer a license from a filename.

## Approved TDD seams

1. **Battle commands and observable state:** legal and illegal movement/actions, ownership, simultaneous wrapping shifts, fixed warnings, damage, results, and reset. This does not evaluate artistic readability or balance.
2. **Encounter and dialogue flow:** real scene transitions, dialogue advance/skip, input gating, battle outcomes/retry/return, and prevention of repeat activation from one key press. This does not exhaustively test combat rules or audio quality.
3. **Animation resource loading/playback:** named clips, supplied ordering, dimensions, alpha, and ability to load/play imported deliveries. This does not establish artistic intent or final playback timing.

Work one failing behavior test and minimum implementation at a time. Do not mock owned modules or test private helpers. Keep existing controller/import regressions.

## Out of scope

Real-time combat, Arc/tile spending, weapon charge modes, crafting, shops, branching mercy routes, extra enemy encounters, additional biomes, rhythm combat, save files, a complete story, and new generated music or art.

## Completion checks

- All new imports load without resource/parser errors; source hashes and original transparency are preserved.
- The existing regression suites and new public-seam suites pass.
- The complete village/forest/dialogue/battle/retry/return journey is exercised in Godot.
- Shift can be demonstrated avoiding a fixed warning at the cost of the attack action.
- Dialogue remains translucent and prevents simultaneous exploration/combat input.
- Supplied music plays and can be muted.
- Standards and specification reviews remain separate; defects are addressed before the final push.
- The final report distinguishes demonstrated behavior, automated checks, and unverified export/art/license assumptions.
