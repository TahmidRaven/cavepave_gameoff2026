# Reference-based combat replacement

**December 1 control update:** current source uses WASD/arrows movement, J/K spell
slots, held L weapon fire, Space/R shuffle and Esc menu. This supersedes the older
key layouts recorded below; exploration controls and older exports are unchanged.

## Authority and scope

**November 24, 2026 revision:** the user asked for combat closer to ordinary
*One Step From Eden*, after checking online gameplay. This supersedes the
whole-board Serif-specific movement and default shuffle charm below. The
production fight now uses split territories, fixed forward aim, independent
enemy patrol and live attacks during reload. Story, assets, HP and controls stay.

**Attack-variety follow-up:** the user rejected the shooting-heavy result and
approved a rework around directional slashes, delayed area attacks, persistent
traps and shields. This supersedes the burst/power default kit and the first
split-board preview's held-fire driver. It changes actual damage/positioning rules,
not just projectile appearances.

The earlier instruction rejected the previous gameplay design: remove it and
follow https://youtu.be/iEs6wmNmVs4. This supersedes Q1–Q16's combat rules in
`abandoned-village-realtime.md`, including row Shift, territory restrictions,
nearest-row aiming, the no-deck choice, stationary Scar, and old balance. No
selectable legacy mode remains. Story canon and supplied assets remain intact.

Baseline: `2768d90`. Retain exploration/dialogue, supplied animation/audio, m5x7,
authored scenes/resources, lifecycle/focus safeguards, and old release archives.

## Evidence, not guessed frame timings

For this revision, inspected Wanderbots' [PC gameplay](https://www.youtube.com/watch?v=oI2zwATsjeI)
at 5:30 (tutorial board/controls) and 11:20–11:22 (combat, forward attacks, two
loaded spells and changing mana). Also consulted the [official site](https://www.onestepfromeden.com/)
and its [release trailer](https://www.youtube.com/watch?v=LYJ2Rv_GOqg), plus the
[contemporary controls/combat review](https://gbatemp.net/review/one-step-from-eden.1386).
These distinguish the ordinary blue/red 4×4 territories from the earlier special
boss example. Our movement intervals, patrol and attacks are original tuning,
not measured frame timings or a reproduction of Eden's enemy AI.

Historical special-boss evidence:

Actual paused video frames inspected at 14s, 30s, 43s and 48s show two spell
slots, mana out of eight, empty-deck shuffling, shield, damaged tiles, horizontal
sword waves and scattered tile warnings. At 48s the player is on the right half.
These samples are not a complete frame-by-frame timing audit.

Supporting community database pages: [controls](https://onestepfromedencd.miraheze.org/wiki/How_to_Play),
[Serif](https://onestepfromedencd.miraheze.org/wiki/Serif),
[Shuffle](https://onestepfromedencd.miraheze.org/wiki/Shuffle),
[Tile](https://onestepfromedencd.miraheze.org/wiki/Tile),
[Focus](https://onestepfromedencd.miraheze.org/wiki/Focus),
[Ambient Burst](https://onestepfromedencd.miraheze.org/wiki/Ambient_Burst),
[Pocket Watch](https://onestepfromedencd.miraheze.org/wiki/Pocket_Watch).

Focus adds spell power **on cast**, not on shuffle. Ambient Burst fires one shot
per spell cast so far; it is not a passive extra shot on every cast. The video's
shuffle time-stop comes from an artifact, not universal shuffle rules. Its title
says exponential, but the creator's stated formula is quadratic.

## Replacement contract

- Realtime orthogonal steps on an 8×4 board: Arthur uses the blue left 4×4,
  Scar the red right 4×4. No Claim, territory transfer, row translation or
  wrapping. Occupied and broken tiles block movement. Cracked
  tiles break when left, then recover on an editable timer.
- Arthur always faces right and Scar left. Weapons/spells follow that direction,
  never auto-aim at an enemy. The latest direction press immediately interrupts
  held movement; holding repeats at the authored interval. Releasing that key
  falls back to another held direction. Gold reticles show loaded strike cells.
- WASD/arrows move; Q/C cast the two loaded slots; hold Space for the free weapon;
  R shuffles; Esc pauses. This user-requested revision supersedes X weapon /
  Space shuffle and the initial arrows/QW/E mapping. Exploration input is unchanged.
- Two-slot hand, randomized draw pile, mana costs and regeneration. Successful
  casts replace the left slot with the next draw; using the right slot moves the
  previous left card right. Failed casts spend nothing. Empty decks automatically
  reload; manual shuffle discards the remaining hand. Shuffle starts at 2.5s,
  grows 0.15s to 3s, and removes 40% of shield.
- The default six-card kit is Gale Cleave (90 damage, two columns deep and three
  rows wide), Starfall (75 damage in a cross four tiles ahead after 0.65s),
  Thorn Sigil (four tiles ahead, 0.35s arming, five-second lifetime, one 65-damage
  trigger and 1.2s enemy movement root), Bark Guard, Mend and Seed Bolt. Only the
  last card is a projectile. Slash range requires front-line positioning; delayed
  casts lock cells/origin/damage on cast. Traps do not block movement, auto-aim or
  repeatedly damage an occupant. Roots stop movement, not attacks. Replanting
  the same sigil replaces it. Names, attack tuning and effect art/code are ours.
  Burst/power and immediate targeted-strike Resources remain optional authored
  content, not default combat. This is not an exact reference build port.
  The production kit no longer includes the one-second shuffle time-stop. Mana,
  attacks and enemy movement continue during reload; the free weapon remains
  usable. Optional explicitly authored freeze resources remain supported/tested.
- Five production sequences: front-line scythe sweeps, splitting cross rain,
  staggered 2×2 ground eruptions, horizontal waves and bomb chain reactions.
  Sweeps/eruptions are tile damage with distinct arc/pillar visuals, not bullets.
  Warnings stay locked and show their countdown on affected tiles. Split-board
  warnings/bomb placement target Arthur's half. No compulsory wave push.
  Scar follows a predictable cardinal patrol every 0.65s independently of the
  attack clock, obeying territory/obstacle/terrain rules. Empty pattern fixtures
  are inert; an authored active encounter patrols during windup and recovery.
- Mana and reload meters use authored HUD Controls, without adding card paragraphs
  or a coaching panel. The reload meter appears only during shuffles.
- Keep complete hit-batch outcomes (simultaneous KO is defeat), retry and explicit
  pause/resume/focus handling. Retry resets deck, mana, shield, power, terrain,
  attack sequence, all projectiles and all pending delayed effects.
- `CombatFields` owns spatial effect scheduling, arming, one-shot triggers and
  cleanup; `SpatialEffects` only draws state. The cosmetic impact cap never cancels
  a pending blast or armed trap. Arthur uses the original melee animation for
  non-projectile casts; shield arcs/root vines show active status. Animation poses
  never block legal inputs or gate damage.

Tuning is our editable first-pass data, not measured reference values or proven
beginner balance. No reference art/audio, procedural campaign, full upgrade/status
catalog, Serif resurrection or reference story is copied.

Latest user revision: Arthur **600 HP**, Scar **800 HP**, compact HUD without the
coaching panel or permanent card descriptions. See [readability/controls contract](combat-readability.md).

## Verification seams

Reuse the previously approved public seams: instantiated production scenes and
Inspector Resources, physical/InputMap events, observable state/signals, and
actual exploration → encounter → aftermath flow. Replace obsolete Shift tests,
not the scenes/input/resources seam. Cover movement/facing, hand/mana/reload,
burst/power, terrain/attacks, pause/focus/outcomes/reset, configurable encounters,
rendered journeys and single-threaded Web export. No private-method tests/mocks.

Separate standards and specification reviews compare against this contract and
baseline, not yesterday's superseded gameplay agreement. Independent human
balance/audio and hosted itch.io checks remain release work.

Historical first split-board verification (before the attack-variety follow-up):
clean Godot 4.7.2 import and all 18 headless suites
pass. Updated real-input checks cover territory boundaries, opposite-side/odd
board rejection, interruptible movement, live shuffle pressure, enemy patrol,
strike reticles and mana/reload HUD. Headless full-kit routes: 19.80–20.00s,
27–28 casts/four shuffles, 600 HP. Weapon-only: 113.58s, 240 HP. Normal-speed
rendered full-kit route: 24.13s, 30 casts/five shuffles, 586 HP; victory, retry,
defeat and captures pass. A second accelerated rendered pass (19.82s) verifies
the final darker board presentation. The accelerated world suites retain exit-time audio/
ObjectDB cleanup warnings. These routes are not human difficulty evidence.
No cracked installation/assets were used, no release package was rebuilt,
and no publication was performed.

Attack-variety verification: all 19 headless suites pass, including actual slash
range/row misses, original melee animation, delayed locked blast and enemy dodge,
armed trap entry/one-hit/root/expiry, explicit freeze, pause and complete cleanup.
Initial mixed-kit route: 22.63s, 24 casts/four shuffles, 600 HP; spells-only route:
20.23s, 24 casts/four shuffles, 600 HP. Weapon-only route: 107.32s, 420 HP.
Hands are randomized; these are observed scripted routes, not human balance results.
Final recheck: all 19 suites pass; mixed kit 17.07s, 20 casts/three shuffles,
eight basic weapon shots. Spells-only recheck 20.83s, 24 casts/four shuffles,
zero basic shots. Normal-speed rendered spells-only victory/retry/defeat also
passes: 16.72s, 21 casts/three shuffles, 600 HP, zero basic shots. The spatial suite
additionally proves that the cosmetic cap preserves pending damage and roots do
not cancel enemy attacks. Close-up slash/mark/sigil/root captures and a new 30s
production-default, deliberate spell-only video/GIF preview were checked.
