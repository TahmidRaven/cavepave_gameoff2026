# Pixel arena polish and first-miniboss balance

Historical milestone: later [controls/readability changes](combat-readability.md)
raise Arthur to 600 HP and use Space fire/R shuffle. The 200-HP/X results below
remain evidence of this earlier milestone, not current defaults.

User request: use free online tiles (including broken terrain), pixel VFX, and
balance the boss HP. Baseline `1491b05`; preserve Ker's supplied opening, supplied
characters/audio, WASD/QCX controls, reference combat mechanics and old archives.

## Assets and presentation

- Use Kenney's **Roguelike Caves & Dungeons** tiles, kuro hina/kurohina's **Spark
  effect**, and CptDrunkBear's **Pixel Explosion**, declared **CC0** by their source
  pages. Keep source URLs, original files/license, hashes and derivative notes.
  Do not use packs with conflicting license metadata or add any audio.
- Distinct intact, cracked and broken floor textures; the large jagged hole is a
  documented CC0 tile derivative. Original sheet remains untouched. Nearest
  filtering; warnings retain outlines and readable red contrast over the art.
- Native scene-authored AnimatedSprite2D effects for damage, shield absorption,
  spell casting/healing/power, tile breaking and bomb explosions. Presentation
  must not change hitboxes, damage, timing or input availability.
- Bound active effects, free after animation, clear on retry/outcomes. Whole-arena
  pause freezes everything; shuffle charm freezes world effects but not casting
  feedback. Keep VFX below the HUD through scene order, not an excessive z-index.

## HP tuning

Test **800 Scar HP**, down from 2,000, as a first-pass miniboss value. Arthur's HP,
weapon, deck and enemy damage/patterns stay unchanged. The 2-damage/0.15s weapon's
ideal uninterrupted budget changes from 150s to 60s; real dodging/alignment costs
time and spells shorten the fight. Record actual deterministic script results,
including a weapon-focused route, not just the fast full-kit driver's result.
Do not call this human-validated balance or guarantee a first-try win.

## Verification

Reuse approved seams: actual scenes/Inspector Resources, real input, observable
combat state and rendered journeys. Red→green tests cover authored tile/VFX
resources, actual impact/cast/break/explosion spawns, pause/chrono cleanup and new
HP budget. Retain all dialogue, frame provenance, gameplay and flow regressions.
Separate standards/spec reviews; import, rendered native checks and clean Web
export compatibility. Existing release archives stay unchanged. Update current
docs/Notion with actual evidence and limits; full biome content is not in scope.

## Observed verification

Implementation saved/pushed in `792059e`; `06da767` protects the upstream license
from Git EOL normalization so committed bytes also match the manifest. The short
[Notion dashboard](https://app.notion.com/p/410fcc804130800db25af9f051202fb8) and all
seven existing subpages are reconciled without removing historical/planned content.

- All **16 Godot 4.7.2 headless suites pass**, including actual authored terrain,
  weapon/cast/break and bomb explosion events, active cap, pause/charm, cleanup,
  optional-effect failure and plain replacement-scene playback/cleanup.
- Scripted 800-HP full-kit runs: **17.23–18.77s**, **21–23 casts**, **three
  shuffles**, **200/200 HP**. Production deck order is randomized; these are
  observed runs, not a fixed timing guarantee. Normal-speed rendered full kit:
  **17.38s / 17.47s** (final recheck), **22 casts**, **three shuffles**, **200 HP**.
- Weapon-only: **74.08s headless / 74.03s rendered**, **80/200 HP**, **zero casts
  or shuffles**. All five patterns, victory, full retry and idle defeat pass.
  Driver reaction/alignment is not a human playtest; 800 HP remains tunable.
- Native rendered checks cover textured warnings over intact/cracked/broken tiles,
  small impact sparks, terrain break, imported bomb explosion, spell feedback,
  HUD order and actual exploration/encounter controls. Captures/logs remain local
  under ignored `builds/qa/combat-polish/`.
- Separate standards/spec reviews against `1491b05`: two standards defects fixed
  (optional VFX blocked start; replacement scenes lacked guaranteed playback and
  cleanup). Follow-up standards review: no remaining findings. Spec: no findings.
  Optional presentation diagnostics are separate from fatal gameplay config;
  malformed/missing VFX skip safely. Presenter owns animation and completion cleanup.
- Importer rerun verifies all **20 selected originals/derivatives / 100,930 bytes**;
  corrupt cached-source and differing-output probes reject without overwriting.
  All **124 original handoff files / 8,661,925 bytes** rehash unchanged. All three
  historical ZIPs in the original project's builds folder match recorded hashes.
- Clean editor import and single-threaded Compatibility **Web export** pass with
  no warnings/errors. Local HTTP startup loads canvas/runtime without isolation
  headers or console warnings/errors. Browser screenshots were unavailable because
  the desktop tab was hidden even after focus; do not claim a current Web gameplay
  or visual pass. Task browser tabs and temporary HTTP server were closed. No new
  distributable ZIP was made; older packages retain their original controls,
  opening, terrain and 2,000-HP tuning. Hosted iframe, platform/focus matrix,
  full replacement-browser victory, human balance/audio and final rights/credits
  remain release work.
