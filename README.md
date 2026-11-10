# github_gameooff2026

Use **Godot 4.7.2 stable** for this project.

## Arthur versus Scar demo

Open `project.godot` and press **F6** on `scenes/demo.tscn`, or **F5** to run the
project. Read the village introduction, follow the path right, and press **E**
at the forest trail. Approach Scar and press **E** again to start the field test.
The old coastal prototype remains available in `scenes/main.tscn`.

The demo keeps its 1280 × 720 playfield above a compact 144-pixel ground extension
(1280 × 864 total). Translucent dialogue sits over each area's own ground, not the
characters: village road in the village, leaf-covered floor in the forest.
Dialogue body text is centered; speaker names and controls keep their positions.
Dialogue, HUD, buttons, and board labels use the supplied **m5x7** pixel font;
[font provenance and license evidence](assets/fonts/README.md) are recorded.

| Context | Controls |
| --- | --- |
| Exploration | WASD / arrows to walk, Shift to run, Space to hop, E to interact |
| Dialogue | E reveals the current line, then advances; touch devices show a tappable Continue button |
| Battle | Tap WASD / arrows, or click a friendly tile, for one orthogonal step |
| Actions | 1 Attack, 2 Shift then Left/Right for your highlighted row, 3 Wait; Claim is hidden |
| Confirmation | Read Safe/damage, then click Confirm or press Enter; Esc cancels without spending an action |
| Music | M or the music button toggles the supplied tracks |
| Results | Retry or Leave; a fresh interaction replays Scar |

White exploration controls appear inside the dialogue header only while a conversation
is open. There is no permanent bottom controls strip during exploration or combat.
At the forest trail, village return, or Scar interaction, the existing top prompt
explicitly says **Press E**; it does not show that instruction between interactions.

### Learn inside the first fight

After Scar's conversation, skippable coaching teaches a safe step, Attack, and
one **Left Shift of Arthur's row** during the **real encounter**. The gold STEP
marker shows where to move; only the relevant action is shown while teaching it.
The action preview says **Safe** or **Arthur will take 2 damage.** before you
confirm. Invalid attacks show why they cannot be confirmed. A warning covers an
entire column: moving up/down within it does not dodge the shot. The red **SHOT**
strips show exactly where Scar will fire after your action.

The fight shows one contextual instruction, not a permanent rules sheet. Shift
highlights Arthur's row and offers just Left/Right. Its looping preview slides the
tiles and actors while the red shot strips stay put; nothing is spent until
confirmation. After coaching, click another row on the board to select it instead.
Cancel stops the preview and restores the original positions.

**Skip guide** dismisses coaching without resetting your HP, damage, tiles, or
round. Completing the lessons also continues the same fight. Retry resets the
encounter; skipped/completed coaching is not forced on later attempts. There is
no separate practice battle or Start fight transition anymore.

Arthur's opening and Scar line are unchanged. The victory line now says
"Shifting the battlefield changed the outcome." The Field notes
use the user's reviewed trail/combat wording, including a line break before the
Shift explanation. Coaching is displayed separately.

Scar warns before each round. Arthur may step once, then take one action.
Attack deals 2 damage when Arthur and Scar share a row. Shift wraps a row,
carrying its tiles, ownership, and actors; the warning **stays fixed**. The barrage
covers two adjacent columns so **one Shift can escape**, without combining it
with a step. Shift still replaces your attack that round. Arthur has 6 HP; Scar
has 8 HP. Claim remains implemented in the rules model, not this beginner UI.

### Implementation

- `scripts/combat/battle_rules.gd` owns commands/state independently of visuals.
- `scenes/combat/battle.tscn` presents the board, previews, HP, and outcomes.
- `scripts/demo_game.gd` gates exploration/dialogue/battle and supplied music.
- `scenes/ui/dialogue_box.tscn` provides reusable translucent typed dialogue.
- [Specification](docs/plans/scar-demo.md), [tasks](TODO.md),
  [tests](tests/README.md), and [asset provenance](assets/README.md).

This is a mechanics demonstration, not the final village chapter or canon story.
Playback timing and simple streak/hit/disabled effects are provisional; the
delivery has no authored timing or separate projectile/impact/death art.
No new audio was generated. Branches, shops, crafting, Arc, weapon charge,
additional enemies and persistence remain outside this mechanics slice.
Confirm final art/audio redistribution permissions and credits before release.

### itch.io browser export

The **Web** preset targets Godot 4.7.2 HTML5 with threading disabled, so itch.io
does not need SharedArrayBuffer isolation headers. Export to
`builds/itch-html5/index.html`, then ZIP that folder's contents with `index.html`
at the archive root. Generated files under `builds/` are ignored by Git.
Use itch.io's **HTML** project type and mark the ZIP **This file will be played
in the browser**; the intended viewport is **1280 × 864**. See
[build notes](docs/builds/itch-html5.md) for commands and validation limits.
