# Combat controls, health and less text

Baseline `53d9abf`. User requests: remap shooting to **Space**, set Arthur to
**600 HP**, and remove excessive text from the fight scene.

- Space replaces X for held weapon fire. Manual shuffle moves from Space to R to
  avoid firing and reloading together; exhausted decks still shuffle automatically.
  WASD/arrows and Q/C stay; exploration Space still hops and E still interacts.
- Arthur starts/resets/heals up to 600 HP. Scar remains 800 HP. Damage, movement,
  spell kit, terrain, VFX and enemy patterns do not change.
- Remove the coaching panel/timer/skip flow and permanent card descriptions.
  Compact cards retain name, key and cost, with details available on hover.
  Keep HP bars/numbers, mana, active shield/power/reload status, short warning names
  and one compact controls line. Remove idle slogans, deck counter and repeated
  warning instructions. Pause/result menus and actual encounter/return stay.
- Keep Ker's exact opening, original assets/audio, m5x7, editable scenes/Resources,
  focus/input release gating and HTML5 support. Preserve existing archives and
  original main-worktree changes. Prior 200-HP/X/Space-shuffle evidence is historical.

## Verification

Red tests confirmed the old HP, wrong physical mappings and verbose HUD fail the
new contract. Green checks must prove physical Space fires without shuffle, R
shuffles without fire, X no longer fires; production start/retry use 600 HP;
Mend cannot exceed 600; no Guide/description nodes remain and concise labels
are authored native controls. Run all 16 suites plus rendered HUD/world/fight
checks and clean import/Web export. Separate standards/specification reviews;
record actual scripted routes without claiming human balance approval.

## Results

- All **16 headless suites pass**. Focused regressions failed against the old
  HP/mappings/HUD, then passed after implementation. Physical Space/R/X and
  unchanged exploration keys, 600-HP start/retry/heal cap, actual world flow,
  outcomes, pause/focus, terrain/VFX and original Ker source remain covered.
- Full-kit headless samples: **20.27s / 20.67s**, **24 casts / four shuffles**,
  **600 HP remaining**. Weapon-only: **74.08s**, **zero casts/shuffles**, **480 HP**.
  Native rendered full-kit: **23.48s**, **26 casts / four shuffles**, **600 HP**.
  All five patterns, complete retry and idle defeat pass. These are randomized-hand
  scripted routes, not human difficulty or audio approval.
- Normal-speed rendered world flow, compact HUD/fight and native spell tooltip
  checks pass. Captures/logs stay under ignored `builds/qa/combat-readability/`.
- Separate standards/spec reviews found the same native-tooltip issue: Labels
  ignored mouse input. Both now use native PASS filtering; a viewport mouse-motion
  regression reaches each label and a rendered capture shows the actual tooltip.
  Both follow-up reviews have no remaining findings.
- Final editor import and single-threaded Compatibility Web export pass without
  warnings/errors. No current Web gameplay/visual pass or new distributable ZIP is
  claimed; previous packages stay unchanged. Accelerated world exits retain known
  two-to-four ObjectDB cleanup warnings; normal-speed rendered checks are clean.
- Updated the existing short Notion dashboard and all seven subpages; older
  control/health/coaching evidence is labelled historical, planned chapter work
  and release limits remain separate. No new audit or publication is claimed.
