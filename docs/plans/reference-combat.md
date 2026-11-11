# Reference-based combat replacement

## Authority and scope

The user's latest instruction rejects yesterday's gameplay design: remove it and
follow https://youtu.be/iEs6wmNmVs4. This supersedes Q1–Q16's combat rules in
`abandoned-village-realtime.md`, including row Shift, territory restrictions,
nearest-row aiming, the no-deck choice, stationary Scar, and old balance. No
selectable legacy mode remains. Story canon and supplied assets remain intact.

Baseline: `2768d90`. Retain exploration/dialogue, supplied animation/audio, m5x7,
authored scenes/resources, lifecycle/focus safeguards, and old release archives.

## Evidence, not guessed frame timings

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

- Realtime orthogonal steps on an 8×4 neutral board. No ownership, Claim, row
  translation or wrapping. Occupied and broken tiles block movement. Cracked
  tiles break when left, then recover on an editable timer.
- Match this **Serif** encounter's whole-board access, not ordinary Eden's split
  territories. Face right on the left half and left on the right half; weapons
  and spells follow that direction, never auto-aim at an enemy.
- WASD/arrows move; Q/C cast the two loaded slots; hold Space for the free weapon;
  R shuffles; Esc pauses. This user-requested revision supersedes X weapon /
  Space shuffle and the initial arrows/QW/E mapping. Exploration input is unchanged.
- Two-slot hand, randomized draw pile, mana costs and regeneration. Successful
  casts replace the left slot with the next draw; using the right slot moves the
  previous left card right. Failed casts spend nothing. Empty decks automatically
  reload; manual shuffle discards the remaining hand. Shuffle starts at 2.5s,
  grows 0.15s to 3s, and removes 40% of shield.
- Our editable six-card kit represents the clip's essential roles: accumulating
  burst, spell-power growth, shield, healing, forward targeted strike and a basic
  shot. Names/art are ours. No claim of an exact seven-card upgraded build port.
  An explicit kit setting supplies the clip's one-second shuffle time-stop;
  movement/casting remain possible while world attacks/mana/reload are frozen.
- Replace the old lane/two-column alternation with authored spatial sequences:
  moving column charges, splitting cross rain, horizontal multi-row waves,
  vertical projectiles and bomb chain reactions. Keep warnings locked to their
  announced cells. Scar changes position independently of Arthur's input.
- Keep complete hit-batch outcomes (simultaneous KO is defeat), retry and explicit
  pause/resume/focus handling. Retry resets deck, mana, shield, power, terrain,
  attack sequence, all projectiles and all pending delayed effects.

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
