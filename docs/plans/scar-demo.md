# Arthur versus Scar demonstration

> Historical turn-based contract. Superseded by the approved
> [realtime Scar slice](abandoned-village-realtime.md) on November 11, 2026.
> Retained as history; the turn engine is no longer a selectable game mode.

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
- The first encounter exposes Attack, Shift, and Wait. Claim is hidden and blocked by the encounter interface; its model rule is retained for later design. Invalid commands change nothing and consume no allowance.
- Attack is one ranged attack against Scar when both actors share a row; intervening ownership does not block the shot.
- Claim converts one orthogonally adjacent, unoccupied enemy tile to Arthur's ownership. It costs the action, deals no damage, and makes that tile available for movement in a later round.
- Shift selects any row and moves it one cell left or right. Tiles, tile ownership, and actors travel together. The row wraps across the entire shared board. It costs the action but has no additional resource cost.
- Warnings remain fixed at their announced coordinates, even if Scar moves. Resolve simultaneous tile/actor movement without overlap or deletion.
- Wait consumes the action without changing the board.
- After Arthur's action, a surviving Scar resolves its previously announced warning against Arthur's resulting position.
- A lethal Arthur attack wins before Scar can retaliate. Defeat stops further commands.
- Scar alternates a single-column shot and a two-column barrage: Arthur's announced column and the next column to its right, wrapping at the board edge. One correctly directed Shift of Arthur's row must suffice to escape; Move + Shift combinations are deferred to later enemy designs.
- Retry restores HP, tile IDs and ownership, positions, movement allowance, warning, round counter, presentation, and pending actions.
- Selecting Attack, Shift, or Wait does not execute it. Before confirmation, show "Safe" or "Arthur will take 2 damage." once, next to Confirm. Illegal targets show their rejection reason instead of Safe. Cancel spends nothing; moving cancels any stale action selection. Finishing blows correctly predict no retaliation.
- Forecast the actual command outcome without modifying live state; confirmation is the only point at which the selected action spends the turn.

## Presentation and asset limitations

### Approved tutorial and UI follow-up

The latest user approval replaces the separate practice battle with skippable
coaching **inside the actual first Scar encounter**. Teach one safe step, a
same-row Attack with consequence confirmation, then a single Shift that escapes
the two-column barrage. Damage, movement, and elapsed rounds are real and persist
when coaching finishes or is skipped. Do not restart the encounter at that point.
Offer Skip guide throughout coaching, including a safe queued skip during an
animation. A retry still resets the encounter; once coaching is seen or skipped,
replays/retries need not force it again. Keep exploration frozen during combat.

Hide Claim initially, including its shortcut. Beginner shortcuts are 1 Attack,
2 Shift, 3 Wait; Enter confirms a selected action and Esc cancels. HP and damage
stay unchanged. Do not add later enemies, harder combinations, or an easier
damage setting merely to implement this onboarding change.

Preserve Arthur's introduction, Scar line, and non-victory aftermath dialogue.
The reviewed victory line is "Scar is disabled. Shifting the battlefield changed
the outcome." Center-align dialogue body paragraphs, including explicit D4 line
breaks, while keeping speaker and controls placement, typing, and continuation.
The user has reviewed and replaced Field notes D2 (trail/opponent/E instruction)
and D4 (one step then Attack/Shift/Wait; a separate line explains that Shift
carries tiles & fighters, not the attack warning). Use those exact supplied replacements,
including D4's explicit line break. Coaching guidance is separate from story dialogue.

Keep the compact translucent dialogue over the area's ground extension, E-only keyboard
advance, and a touch Continue button. Use the supplied m5x7 font; previously white
text is #A1B2EA. Test tutorial flow through the existing command/encounter seams.
The exploration control reminder is an explicit exception: pure white (#FFFFFF)
inside the dialogue header; leave all other text and accent colors unchanged.

Show the exploration control reminder inside the dialogue panel only while it is
open; no permanent controls strip or its dark backing during exploration. Keep
the existing 144-pixel dock and readable speaker/text/E or touch Continue. Extend
each area's own ground beneath it: village road only in the village, leaf-covered
floor in the forest, including after battle return and when switching zones.
Use the existing exploration prompt to show "Press E" when Arthur is in range to
enter the forest, return to the village, or talk to Scar. Hide that contextual
instruction outside those interaction ranges and during dialogue/battle; do not
restore the permanent controls strip or change transition/input behavior.
Refresh the prompt synchronously when a zone or mode changes, not only in the
next `_process` callback, so an old Press E instruction cannot linger.

### Fight-screen clarity follow-up

The user reported too much fight-screen information and could not understand
Shift or the warnings. Replace the permanent slogan, legend, action-help lines,
long tactical paragraphs, lesson heading, and duplicated forecast with one short
contextual instruction and one consequence label. Keep HP, actions, retry/leave,
and skippable live coaching; show only the relevant action during a lesson.

Show warnings as continuous red **SHOT** strips with downward markers, distinct
from territory borders. Remove per-tile ownership letters. Choosing Shift
highlights Arthur's row and offers Left/Right. Another row remains selectable by
clicking the board outside the constrained lesson. Preview the entire row sliding
with its tiles and actors while the shot strips visibly stay fixed. This is a
looping presentation only: no movement allowance, damage, ownership, or round is
spent until confirmation. Cancel, row/action changes, retry, and return must stop
the preview cleanly. Do not change combat rules or story dialogue for this pass.

- Preserve source pixels, alpha, numeric frame order, supplied duplicate frames, and all original files. Do not guess new animation partitions when the delivery has explicit action folders.
- Arthur base idle 0–4, melee preview 5–15, and walk 17–22 retain their existing partitions. Frame 16 remains available for review without inventing a new gameplay action.
- Scar's supplied folders define idle 0–1, prep 2–15, shoot 0–4, and walk 5–18.
- Animation rates are explicitly provisional and tunable because the handoff contains no authored timing.
- Use a simple light streak, hit flash, and disabled/fade presentation where projectile/impact/defeat art is absent. Do not claim those are supplied illustrations.
- Use supplied village ground/props and forest layers. Transparent source layers remain in the asset archive but need not be instantiated as visible scenery.
- No source license files were provided. Record attribution/provenance and outstanding redistribution confirmation; do not infer a license from a filename.

## Approved TDD seams

1. **Battle commands and observable state:** legal and illegal movement/actions, ownership, simultaneous wrapping shifts, fixed warnings, non-mutating consequence forecasts, damage, results, and reset. This does not evaluate artistic readability or balance.
2. **Encounter and dialogue flow:** real scene transitions, dialogue advance/skip, inline coaching, action selection/cancel/confirmation, input gating, battle outcomes/retry/return, and prevention of repeat activation from one key press. This does not exhaustively test combat rules or audio quality.
3. **Animation resource loading/playback:** named clips, supplied ordering, dimensions, alpha, and ability to load/play imported deliveries. This does not establish artistic intent or final playback timing.

Work one failing behavior test and minimum implementation at a time. Do not mock owned modules or test private helpers. Keep existing controller/import regressions.

## Approved HTML5 packaging follow-up

The user requested saving/pushing the finished changes, closing the running demo,
and building an itch.io ZIP, then selected **Browser / HTML5**. Add a Web preset
with threads disabled, use matching Godot 4.7.2 templates, and export from a clean
committed snapshot. Package `index.html` and all companions at the ZIP root; keep
generated binaries out of Git and record the source commit/checksum. Verify the
export and browser launch as far as the available environment permits; explicitly
report checks that could not be run. This does not authorize an itch.io upload,
publication, more story/combat scope, or a claim of final asset-rights approval.

## Out of scope

Real-time combat, Arc/tile spending, weapon charge modes, crafting, shops, branching mercy routes, extra enemy encounters, additional biomes, rhythm combat, save files, a complete story, and new generated music or art.

## Completion checks

- All new imports load without resource/parser errors; source hashes and original transparency are preserved.
- The existing regression suites and new public-seam suites pass.
- The complete village/forest/dialogue/battle/retry/return journey is exercised in Godot.
- Shift can be demonstrated avoiding a fixed warning at the cost of the attack action.
- One Shift alone can escape the first barrage; consequence previews agree with actual resolution and do not spend an action. Coaching ends/skips without resetting real progress.
- Dialogue remains translucent and prevents simultaneous exploration/combat input.
- Supplied music plays and can be muted.
- Standards and specification reviews remain separate; defects are addressed before the final push.
- The final report distinguishes demonstrated behavior, automated checks, and unverified export/art/license assumptions.
