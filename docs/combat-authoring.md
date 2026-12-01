# Reference combat authoring

Current authority: [reference replacement, November 24 revision](plans/reference-combat.md).
The production fight follows ordinary Eden's split territories, superseding the
earlier whole-board special-boss setup. The older row-Shift contract is superseded.

## Tuning without code edits

Open `scenes/combat/arena.tscn`:

1. Arthur/Scar **Stats** own HP, movement/fire timing, weapon damage/speed and hit
   protection. Scar's **Move Interval** controls the independent cardinal patrol
   (default 0.65s); Arthur's controls held step repeat (0.1s). A new direction
   interrupts the repeat cooldown immediately. **Spawn Cell** uses zero-based grid
   coordinates. Defaults `(1,2)` and `(6,2)`; use **Make Unique** for shared resources.
2. Arena **Layout** owns dimensions, split territories, initial damaged cells and repair time.
   The production split assigns the left half to Arthur and right half to Scar;
   an even column count and correctly sided spawns are required. Neither can cross
   the center line, and both face forward. Neutral authored layouts remain supported.
   A 6×3 board is supported with valid spawns. Resize **Board** for pixel placement;
   actors/projectiles/bombs derive positions from that rectangle.
3. Arena **Loadout** owns the spell array, maximum/regenerating mana, shuffle
   timing/growth/cap, shield loss and explicit shuffle time-stop artifact duration.
   `shuffle_seed = 0` randomizes; nonzero seeds reproduce authored deck orders.
   `resources/combat/spells/` contains each card's ID, name, cost, description,
   effect, amount, color, projectile speed, burst cadence and forward strike range.
   Spatial spells also expose **Area Radius**, **Windup Seconds**, **Duration Seconds**
   and **Root Seconds**. Slash uses a forward rectangle; blast uses a cross centered
   forward; trap uses the authored target cells, arming time and lifetime.
   Production defaults are Gale Cleave, Thorn Sigil, Starfall, shield, heal and one bolt.
   Shared cards are immutable during fights; battle counters are runtime state.
4. Arena **Patterns** sets sequence order. The five production Resources are scythe
   sweep, cross rain, tile eruption, horizontal wave and bomb chain. Each owns windup,
   step cadence, recovery and damage; relevant shapes expose projectile speed,
   volley/row count, decreasing wave height, push distance and bomb HP. Split-board
   rain/stakes/bombs are limited to Arthur's half; waves no longer push by default.
   Scar patrols while an attack runs, but announced shot origins/targets stay locked.
5. **Projectile Scene** and **Bomb Scene** are authored PackedScenes with typed
   roots. Their color/size presentation is editable. No reference art/audio is used.
6. F6 on `battle.tscn` runs the standalone duel. F5 checks the actual dialogue entry.
   Changes take effect on `start()`; mid-fight resource mutation is unsupported.
   Invalid configuration returns false and displays actionable diagnostics.

The `SpellDeck` module owns loading, mana, cast counts and reload timing behind its
cast/shuffle/state interface. `EnemySequence` owns native timer-based windup,
sequence steps and recovery. Attack shapes are Resource logic, not display-name
checks. Adding a new effect/shape is a deliberate code change; tuning existing
content is not. This is a two-fighter encounter, not a general campaign editor.

The authored **Fields** node owns locked delayed attacks, persistent trap arming/
expiry and single-trigger impacts. Its **Impact Seconds** and **Max Impact Visuals**
only tune spent hit feedback; the cap never removes pending damage or traps.
**SpatialEffects** draws arcs, windup rings, blast pillars, sigils and support pulses
from field snapshots. **Line Width** is editable. No generated/extracted art is used.
New effects freeze with world time and clear on stop/retry/results. A root pauses
Scar's movement clock but leaves attacks active. Shield arcs/root vines appear on
the fighter; weapon animations cannot overwrite an active melee cast pose, but
weapons/casts/movement remain legal throughout that pose.

## Presentation and preserved infrastructure

`scenes/ui/main_screen.tscn` is now the startup shell. Its authored Play button
instances `scenes/demo.tscn` once, stops menu music and carries the mute choice
through the game's public music setter. Credits/back do not load a hidden game or
restart the track. The credits list is an editable RichTextLabel with source/license
links; Esc returns and focus follows the visible page. Native Quit is hidden on Web.
Escape during full-game play opens the same menu with Resume instead of Play.
The shell calls the game's public `set_menu_suspended()` contract to freeze the
entire subtree, its dialogue/typewriter and current track. Resume restores the
same game instance/track, with release gating for held controls (including the
shared Space jump/shuffle key); menu and game mute choices stay synchronized.
Direct F6 on the demo/battle scenes still bypasses the menu for authoring.
The full-game wrapper consumes Escape before the standalone battle pause handler;
direct F6 retains that handler. Game-scene substitutions must provide
`get_demo_state()`, `set_menu_suspended()` and `set_music_muted()`.
The upper exploration HUD/shade/title/subtitle and duplicate music button are
removed. `demo.tscn` instead authors a single outlined interaction Label; the
controller shows it only near an exit/Scar, positions it above Arthur and clamps
it to the playfield. M and the wrapper's menu music button remain available.

Card labels, stats and pause/results are actual Controls in
`battle.tscn`; scripts only bind state to them. m5x7 uses native-grid font sizes.
Cards show key/name/cost; spell descriptions are hover tooltips. The coaching
panel/timer and its skip flow are removed. Warning names are short; there is no
idle slogan or deck counter. Shield/power only appear while active, and reload
status only while shuffling. Combat uses WASD/arrows to move, J/K for the two
spell slots, held L for basic fire, Space or R to shuffle, and Esc for the menu.
The spell cards show J/K and one compact controls line uses `|` separators between
control groups. Exploration Space/E remain unchanged.
The blue meter under the hand shows actual mana; the gold reload meter only
appears during shuffle. Loaded targeted strikes show gold crosshairs on the board.
Blue/red tile borders and a center divider distinguish movement territories;
red warning tiles include a filling countdown strip.
Supplied SpriteFrames keep their order, duplicates and transparency. Attack
animation timing never gates legal input. Dialogue remains scene-authored, centered,
with white exploration hints in a bottom footer and E/touch continuation. The
full-width dialogue body centers independently of footer actions. Speaker/footer
left edges and desktop continuation baselines align; m5x7 uses 32px body and 16px
speaker/footer chrome to fit both text and the 44px touch target in the existing
124px panel. Only obsolete combat
instructions/aftermath references were replaced.

The subsequent dialogue correction also replaces the old opening with Ker's
supplied verse. Edit `resources/dialogue/ker_opening.tres`: its complete multiline
text retains the supplied wording except the user's later removal of "It's the
first page". `lines_per_page = 2` enables presentation pagination, with
blank lines ending a stanza/page. Ordinary DialogueLine resources default to zero
(no pagination), so existing conversations are unchanged. Ker's idle view and
village placement are authored in `scenes/characters/ker.tscn` and `demo.tscn`.

Board **Intact/Cracked/Broken Texture** and **Texture Tint** are Inspector fields;
the default AtlasTextures and broken-hole derivative use documented CC0 art.
`resources/combat/presentation/` holds ordered SpriteFrames. The authored
`scenes/combat/effects/effects.tscn` exposes spark/explosion PackedScenes and a
48-effect shared cap. The presenter starts playback and frees sprites on animation
end, including plain replacement AnimatedSprite2D scenes without custom scripts.
Use nonlooping positive-speed animations and a positive speed scale. Optional VFX
diagnostics are available through `presentation_errors()`; invalid effects are
skipped without blocking the encounter. World impacts freeze with shuffle charm;
casting feedback continues. Whole-arena pause freezes both; stop/results/retry clear
both. Scene order keeps effects behind the battle HUD. VFX never gate input or
determine damage, collision or attack timing. Source/license/hash records and the
reproducible importer are under `assets/external/combat_polish/` and `tools/`.

Scar defaults to **800 HP**; Arthur now has **600 HP**. The free weapon's ideal budget is
60s, down from 150s at the superseded 2,000 HP. Prior 200-HP-Arthur scripted routes
took about 17–19s full-kit and 74s weapon-only; human balance/audio testing remains open.

## Timing and reset

Each physics tick accepts player input/casts, advances travelling projectiles,
resolves the pending enemy step, then checks the full hit batch for outcomes.
Projectiles sweep cardinal grid segments and hit the nearest eligible target once;
neutral bombs can be hit by either side and explode into four cardinal shots.
Warnings/shot origins are fixed when a sequence is built, not retargeted on fire.

Whole-arena suspension disables processing for timers, projectiles, animation and
tweens. Native Window/application focus events and lifecycle-managed Web
JavaScriptBridge blur/visibility listeners pause until explicit Resume. Held
transition controls require release. This infrastructure is retained independently
of the rejected gameplay design.

The production kit has **no shuffle charm**: enemy patrol, attacks, travelling
shots, terrain repair, mana and reload continue while Arthur shuffles. The
optional explicitly authored charm freezes enemy patrol/world attacks, projectiles, terrain repair,
mana and reload, not player movement/casting or burst emission. Newly emitted
shots wait in place until world time resumes. Retry clears all runtime state,
including pending burst emissions and chain bombs, before reloading the kit.

## Verification limits

Scene/input/state, authored variations, encounter flow, rendered checks and Web
smoke support implementation claims. The production-default automated driver is
not a human newcomer/balance/audio test. Full biome content, mobile combat controls,
save persistence, final audiovisual approval and asset rights remain separate.
