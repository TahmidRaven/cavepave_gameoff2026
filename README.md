# github_gameooff2026

Use **Godot 4.7.2 stable** for this project.

## Arthur versus Scar demo

Open `project.godot` and press **F6** on `scenes/demo.tscn`, or **F5** to run the
project. Read the village introduction, follow the path right, and press **E**
at the forest trail. Approach Scar and press **E** again to start the field test.
The old coastal prototype remains available in `scenes/main.tscn`.

The demo keeps its 1280 × 720 playfield above a compact 144-pixel road extension
(1280 × 864 total). Translucent dialogue sits over that road, not the characters.
Dialogue, HUD, buttons, and board labels use the supplied **m5x7** pixel font;
[font provenance and license evidence](assets/fonts/README.md) are recorded.

| Context | Controls |
| --- | --- |
| Exploration | WASD / arrows to walk, Shift to run, Space to hop, E to interact |
| Dialogue | E reveals the current line, then advances; touch devices show a tappable Continue button |
| Battle | Tap WASD / arrows, or click a friendly tile, for one orthogonal step |
| Actions | 1 Attack, 2 Claim then click an adjacent enemy tile, 3 Shift then select a row/direction and confirm, 4 Wait |
| Shift preview | Enter confirms; Esc cancels without spending an action |
| Music | M or the music button toggles the supplied tracks |
| Results | Retry encounter or Return to forest; a fresh interaction replays Scar |

### Before the first fight

Scar's original conversation is followed by a short **practice board**, separate
from the real fight. Follow the gold STEP marker, fire once, then use a step plus
**Row 2 → Left Shift** to escape the barrage. Only the relevant action is enabled.
**Skip tutorial** is available throughout practice, including during animations.
On completion, press **E** or **Start fight**. Both paths restore the full starting
board and HP. Retry restarts practice; after skipping/completing, encounter replays
and fight retries do not force the tutorial again. Claim is only an optional tip.

The opening, Scar conversation, and aftermath dialogue wording are unchanged;
tutorial guidance is displayed separately.

Scar warns before each round. Arthur may step once, then take one action.
Attack deals 2 damage when Arthur and Scar share a row. Claim converts one empty
adjacent enemy tile. Shift wraps a row, carrying its tiles, ownership, and actors;
the warning **stays fixed**. A step plus a Shift can escape the wide barrage,
but Shift replaces your attack that round. Arthur has 6 HP; Scar has 8 HP.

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
additional enemies, persistence, and release exports remain outside this slice.
Confirm final art/audio redistribution permissions and credits before release.
