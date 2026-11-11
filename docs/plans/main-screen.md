# Main screen and credits

Baseline `937b2dd`. User requests a main screen and credits for online imports,
using the developer names already recovered from the earlier Discord audit.

## Scope

- Make an authored native main screen the project's startup scene, with Play,
  Credits and desktop Quit. Reuse supplied village art, m5x7 and original title
  music; no new audio/art downloads. Keep the older coastal prototype untouched.
- Play enters the current complete Ker opening, then the existing village/forest
  and Scar flow. Do not skip dialogue, alter combat or load a second game instance
  on duplicate activation. Credits/back must not start the game or restart music.
- Keep the existing music mute control working on the menu/credits and carry its
  value into the game. Keyboard, pointer/touch, explicit focus and Esc-back work.
  Hide Quit on Web rather than pretending to close a browser tab.
- The user's explicit correction supersedes the recovered historical Discord
  roster. Credit **only these people in this exact order**: **Steaksubs — Artist**,
  **Ziya7 — Game Design**, **mergan — Music**, **jklmonth — QA & Programmer**,
  **TahmidRaven — Programmer**. Do not add extra or duplicate team entries.
- Credit the actual online runtime imports: Kenney Vleugels / Kenney (Roguelike
  Caves & Dungeons), kurohina (Spark effect), CptDrunkBear (Pixel Explosion), and
  Daniel Linssen / managore (m5x7). Show work, creator, CC0 declaration and clickable
  source links. Retain original provenance/hash/license records and derivative
  notes. Do not credit unused downloaded packs as though shipped. Credit Godot
  Engine and link its MIT license; do not imply Godot's license covers game assets.
- Add a repository credits document. Keep publisher/license evidence distinct
  from final overall redistribution approval, and preserve prior export archives.

## Verification

Use real scene/UI/key/pointer input and observable state: startup menu, credits
content/source/license coverage, scroll/back/focus, original looping music/mute,
Play into actual Ker dialogue, no duplicate game/audio and native Quit. Verify
actual scene geometry/rendered main/credits/game screens and all existing sixteen
suites. Separate standards/spec reviews, clean import and Web export. Existing
source assets, original audio, story, controls/HP and exploration/battle positions
must stay unchanged; save/push and reopen the full game at its main screen.

## Subsequent dialogue correction

During implementation the user explicitly requested removing **"It's the first
page"** from dialogue. Remove only that line from Ker's actual authored Resource;
all other wording, whitespace and verse order stay unchanged. Pagination remains
eleven pages, with "Welcome to this passage" alone on its page. Compare the
Resource bytes against baseline with exactly this one removal and verify actual
displayed pages; do not hide it with a presentation-only filter.

## Observed verification

- All **17 Godot 4.7.2 headless suites pass**. New startup/UI tests went red
  before the menu existed, then green. The main-screen suite exercises actual
  pointer buttons and keyboard input, exact ordered five-person roles, clickable
  source/license metadata, scroll/focus/back, looping original music and mute
  carry, one actual game instance, approved Ker pages, invalid game configuration
  and real native Quit.
- Four normal-speed rendered suites pass: main/credits/sources/Play/Ker/Quit,
  all eleven approved Ker pages, village/forest/touch/floor and actual battle
  handoff/pause/retry/return. The final second-page capture shows only "Welcome to
  this passage". Source comparison proves the authored Resource differs from
  baseline by only the requested line removal; all other bytes are unchanged.
- Separate standards/spec reviews against `937b2dd`: **no findings**. Original
  124 handoff files and all 20 online originals/derivatives rehash unchanged.
  All three historical ZIPs in the original project's builds folder are unchanged.
- Clean import and single-threaded Compatibility Web export pass without
  warnings/errors at `builds/qa/main-screen/web/`. Quit's Web branch is authored
  and inspected, not a claimed browser-runtime interaction test. Current external
  link launching, Web gameplay/platform focus and final human audio/balance/overall
  redistribution approval remain release checks. No new ZIP/publication.
- Captures/logs remain local under ignored `builds/qa/main-screen/final/`. The
  accelerated world/main-screen tests can retain known two-to-four ObjectDB cleanup
  warnings; all four final normal-speed rendered suite logs are clean.
- Existing short Notion dashboard and all seven subpages are reconciled. The
  explicit five-person roster overrides historical audit roles; older evidence
  remains labelled historical, with planned chapter content and release work kept
  separate. No new Discord audit or publication is claimed.

## Follow-up: Escape opens the in-game menu

User correction: the menu must not be startup-only. In the complete game, Escape
opens the main menu from dialogue, exploration and combat. Show Resume instead of
Play once a game exists; retain Credits/Back and desktop Quit. Escape backs out of
Credits first, then resumes an existing game. Freeze the entire game/typewriter,
movement, timers/hazards/deck and its audio while the menu is open; play only the
original title track there. Resume the same instance/progress and prior in-game
track, carry mute both ways, and require release of transition-held controls.
Space used for keyboard Resume must not leak into an exploration jump or weapon.
Standalone authoring scenes retain their own local battle pause. Preserve the
existing ZIP and build a separately named updated package after verification.

Further user simplification: remove the large upper exploration HUD/shade, area
title, prototype subtitle, generic instructions and duplicate music button. Keep
only outlined, screen-clamped nearby "Press E" prompts above the explorer; hide
them in dialogue/combat. M remains available and the menu provides its music
button. Keep the main-menu title and essential combat HP/mana/cards/warnings.

### Follow-up verification

- All **18 headless suites pass**, including the new actual full-game
  dialogue/exploration/combat menu journey. Tests prove frozen typewriter/state,
  same-instance Resume, credits/back, two-way mute/audio handoff, hidden paused
  visuals, keyboard Resume without a Space jump and release-gated move/fire.
- The upper exploration banner/shade/duplicate music button are actually removed,
  not retained behind a visibility flag. Nearby prompts remain authored native
  labels, follow Arthur's jump and clamp to the playfield at both exits. Current
  controls, 600/800 HP, exact credits, approved verse and actor positions remain.
- A ghost jump from the Resume key failed regression coverage, then passed after
  checking its input edge in physics time and avoiding same-frame unblocking.
  Separate reviews found a duplicate battle-focus-loss callback stealing visible
  menu/credits focus. Both focus cases went red, then green after duplicate pause
  handling stopped re-grabbing the covered local Resume button. Both review
  rechecks have no remaining findings.
- Normal-speed rendered menu/resume, main/credits/entry, village/forest/dialogue
  and real encounter-flow checks pass. Clean import and single-threaded Web export
  pass. Captures/logs are local under `builds/qa/menu-resume/final/`.
- Accelerated audio teardown warnings remain non-clean evidence: verbose samples
  identified MP3 streams/playbacks, with counts varying up to nine in the new
  multi-pause journey. Do not call them a human audio sign-off or silently fix
  unrelated engine cleanup. Browser/actual OS focus/platform tests remain release
  checks; emitted native focus signals cover the regression seam, not that matrix.
