# Abandoned Village realtime combat plan

> **Gameplay superseded:** the user rejected the custom row-Shift combat.
> [Reference replacement](reference-combat.md) is the current combat contract.
> Q1–Q16 and their values below are historical, not implementation authority.
> Biome/story canon and the verbatim Ker verse remain current.

Replace the current deliberate-turn combat with a realtime grid-combat approach,
then build the Abandoned Village around the supplied characters and branching
Raze/Ker story. The user approved the first realtime Scar slice with "go ahead do
it" after Q1–Q16 on November 11, 2026. Later chapter content remains staged.

## Direction supplied by the user

- Reference: https://youtu.be/iEs6wmNmVs4, a 1:04 One Step From Eden
  Saffron-versus-Serif final-boss clip. Public storyboard previews show an 8 × 4
  arena with moving combatants, lane projectiles, large spatial attacks, and a
  card/resource UI. Playback was unavailable, so exact warning, input, and attack
  timings are not established by this inspection. Its endgame build is not a
  beginner balance target.
- Replace turn-based combat, rather than merely shortening turns.
- Prefer Godot-authored scenes, native engine features, and Inspector-editable
  resources over script-generated UI, hidden tuning constants, and fragile glue.
- Keep the existing supplied assets and audio. Do not copy reference-game art,
  audio, or an entire endgame build into this game.
- Run separate standards/specification reviews and update the existing Notion
  pages to reflect the confirmed new approach when the work is done.
- Preserve the working demo/build as a baseline. Current HEAD before migration:
  `cd0f262aae011c27e291cc378341fe2070670094`. The unrelated local
  `project.godot` input serialization remains user work.

## Biome and story supplied by the user

**Abandoned Village** is the first biome. Ker is the first character Arthur meets;
he welcomes Arthur and guides him through the village and its inhabitants. Ker
is a bow-using warrior, Raze's friend, and a potential later boss, not an immediate
opening fight.

Ordinary enemies populate the biome. **Scar** is Raze's scarecrow, guarding the
way to Raze's field and protecting the crops. Scar is the mandatory miniboss from
the demo, not a different enemy called Scarecrow. The three-headed pink mantis is
an optional roaming elite, not another required miniboss.

Raze's farmland has been taken over by surface dwellers. The supplied story offers
a violent route in which Raze is severely injured and Ker subsequently turns on
Arthur, and a peaceful route involving agricultural products bought from gnome
shopkeepers. Offering the products before starting Raze combat avoids both Raze
and Ker fights. Severely injuring Raze makes Ker's fight unavoidable, with no Ker
forgiveness option. Product requirements, prices, injury thresholds, and retry/
persistence consequences still need design decisions.

### Roster

| Character | Supplied role | Open point |
| --- | --- | --- |
| Arthur | Player | Realtime attack/movement/Shift controls and rules. |
| Ker | Poetic, humorous bow warrior; guide and conditional boss | Boss trigger and complete encounter behavior. |
| Raze | Cunning farmland owner and branching antagonist | Product requirements, injury threshold, and encounter behavior. |
| Scar | Raze's tanky crop-guarding scarecrow; miniboss | Realtime pattern and tuning. |
| Ratsman / Ratsguard | Core low-HP, low-damage melee enemies | Distinguishing behaviors and encounter composition. |
| Human-sized mosquito | Fast flying nuisance | Counterplay and asset identity. |
| Crazy stinkbugs | Speedy enemies | Behavior beyond speed and asset availability. |
| Three-headed pink mantis | Optional roaming elite | Distinct encounter behavior and asset availability. |
| Gnome shopkeepers | Merchants supplying agricultural products | Currency, prices, stock, and guarantees against route softlocks. |

## Decision tree

### Confirmed first round

The user accepted Q1–Q4 with "yes to all" on November 11, 2026.

1. Realtime tile movement, independently attacking enemies, readable warnings,
   and our own Attack/row Shift; no reference card/deck system initially.
2. First delivery is a polished realtime Arthur-versus-Scar slice, followed by
   the Abandoned Village in staged milestones. The complete biome remains the goal.
3. Ker introduction → village enemies/shops → mandatory Scar → Raze. Products
   offered before Raze combat avoid Raze/Ker fights; severe injury locks Ker's fight.
4. Scar is the mandatory miniboss; the pink mantis is an optional roaming elite.

### Confirmed second round

The user accepted Q5–Q10 with "yes to all" on November 11, 2026.

5. Configurable 8 × 4 arena, initially two 4 × 4 territories.
6. Repeated orthogonal tile steps while holding a direction; ordinary movement
   requires an unoccupied friendly tile. No one-step allowance or free movement.
7. Manual Shift affects Arthur's current row, one tile left/right with wrapping.
   Tiles, ownership, and fighters travel together; warnings and already-flying
   projectiles do not. Directions share a cooldown; Shift does not pause combat,
   grant invulnerability, or replace an attack opportunity.
8. Holding fire produces free repeated same-row projectiles on an attack interval.
   Arthur can move while firing; projectiles travel and hit the first enemy once.
9. Enemy targets lock when their warning is announced, not during a later retarget.
   Warning and firing intervals are editor-tunable.
10. Dialogue, pause menus, and browser/window focus loss freeze combat. Ordinary
    attacks/Shift do not pause it. Held transition inputs must not leak on resume.

### Confirmed third round and implementation approval

The user accepted the recommended controls, aiming, starter values, Scar patterns,
outcome/reset rules, and public acceptance seams with "go ahead do it".

11. Controls: WASD/arrows move, hold J/left mouse to fire, Q/E Shift left/right,
    Esc pauses; overworld controls remain unchanged.
12. Aiming: fire toward the nearest enemy in Arthur's row, including after wrapping;
    keep last facing if no enemy shares the row; projectiles never home.
13. Allow beginner-focused realtime stat/timing changes instead of retaining the
    old 6/8 HP economy, with all defaults editable and subject to playtesting.
14. First Scar pattern set: stationary except when carried by Shift; repeat an
    announced lane projectile and an announced two-column blast that Shift can escape.
15. Outcomes: immediate victory/defeat after resolving the current hit batch,
    defeat on simultaneous KO, clear hazards, complete retry, no prototype persistence.
16. The public test seams and first-slice completion checks below are approved.

### Approved first-playtest values

These are first-playtest data values, not permanent balance or hidden constants.

| Setting | Proposed starting value |
| --- | --- |
| Arthur / Scar HP | 20 / 160 |
| Basic shot / Scar hit damage | 2 / 2 |
| Arthur / Scar starting cells | (1,2) / (6,2), zero-based |
| Movement repeat interval | 0.15 seconds |
| Basic fire interval | 0.30 seconds |
| Projectile speed | 10 cells per second |
| Shared Shift cooldown | 1.5 seconds |
| Warning duration | 0.8 seconds |
| Enemy recovery after firing | 1.2 seconds |
| Arthur damage grace after a hit | 0.4 seconds; not granted by Shift |

Target a readable first fight, roughly 30–60 seconds in an ordinary playthrough,
not the reference's endgame damage scaling. Adjust the authored resource after
playtesting rather than presenting these values as proven balance.

### Approved first-slice acceptance and test seams

- **Arena commands/input and observable combat state:** real arena scenes, InputMap
  actions, resources, physics/timers, and signals. Verify concurrent movement/fire,
  ownership/occupancy, one-hit projectiles, cooldowns, wrapping, fixed warnings/
  projectile paths, pause/resume, simultaneous outcomes, and clean retry. No mocks,
  private-helper tests, or gameplay waits tied to a presentation animation.
- **Actual encounter flow:** retain the current village/forest approach as the
  prototype entry and replace its Scar fight. Verify dialogue/input handoff,
  outcomes, retry/return, and browser focus/pause. Ker and complete branching content
  arrive in later agreed milestones, not placeholder claims in this first slice.
- **Editor-authored scenes/resources:** load and validate authored configuration,
  animation playback, and distinct attack-pattern resources; demonstrate that a
  teammate can change a supported stat/timing/pattern setting without code edits.
- Native scene tests plus rendered gameplay/editor checks and the single-threaded
  HTML5 export/browser smoke must pass. State separately what screenshots, browser
  smoke, or lack of independent playtesting cannot establish.
- Keep coaching brief and skippable inside the real encounter. Do not constrain a
  player to the legacy exact target-cell/action sequence while enemies run on a clock.

### Decisions unlocked by reference and project inspection

- First-slice tuning remains subject to actual playtesting. Endgame speed is not a
  target; the legacy turn model is superseded, not offered as a parallel game mode.
- Which assets are usable as delivered, which identities need confirmation, and
  what missing-art fallback is acceptable. Do not silently rename Haze to Raze or
  a Lumenfly to a mosquito.
- Shop access, currency acquisition, required products/quantities, transaction
  rules, and how a player can reach the peaceful route without getting stuck.
- What counts as severe injury, whether accidental damage can lock a route, and
  what retry, leaving an encounter, and session/disk persistence restore.
- Public test seams and acceptance scenarios for realtime behavior and branches.

## Godot authoring principles

These constraints govern the approved first slice; shop/progression authoring
belongs to later chapter milestones.

- Reusable actor, arena, encounter, dialogue, shop, and UI scenes should be
  inspectable and editable in the Godot scene tree.
- Native Resources should hold actual varying content and tuning: board layout,
  enemy stats, attack patterns, warning durations, movement/attack intervals,
  Shift settings, dialogue, and encounter/progression definitions.
- Use native signals, InputMap, Timer/animation features, and collision/navigation
  features where they suit the chosen grid rules. Keep authoritative gameplay
  rules in cohesive typed GDScript; do not turn every calculation into a node.
- Do not scatter board dimensions, actor coordinates, display-name checks, prices,
  or story text across controllers. Validate authored configuration and derive
  layout from it.
- Keep interfaces small and modules deep. Add reusable seams where behavior
  actually varies, not speculative managers, parallel combat engines, or global
  event systems without a demonstrated need.
- Preserve the quiet UI direction, supplied m5x7, reviewed dialogue behavior, and
  HTML5 target unless a confirmed realtime requirement changes them.

## Migration baseline and remaining content gaps

The first two bullets describe the replaced legacy baseline, not the current
implementation. The asset/content gaps still apply to the staged chapter.

- The battle rules are a two-actor model with one step, one action, and immediate
  retaliation. The scene waits for presentation before accepting commands. This
  needs a new timing contract, not a speed multiplier on the old turn loop.
- Most battle/dialogue/HUD controls and actor-view sprites are created by scripts.
  Reusable scenes and SpriteFrames already exist, but the new team-editable UI
  and encounters must be authored in the editor rather than keeping that layout
  hidden in controller construction code.
- Arthur and Scar have usable movement/attack presentation. Ker has four idle
  frames, not a complete bow combat set. Ratsman has idle frames; Ratsguard has
  a still image. Haze and Lumenfly assets exist without confirmed Raze/mosquito
  identity. Village character art includes Wabbles; its shop-role mapping still
  needs confirmation. No distinctly named Raze, mosquito, stinkbug, or three-headed
  mantis delivery was found in the current repository.
- Currency, agricultural inventory, shop transactions, branching dialogue, Raze/
  Ker encounter conditions, and save persistence are not implemented.
- Keep Godot 4.7.2 and the single-threaded Compatibility HTML5 export working.
  Preserve the user's current `builds/demoV1.zip`; older build notes/manifest still
  refer to the previous ZIP filename and must not justify overwriting it.

## Milestone sequence

Staged delivery and the first-slice combat contract/test seams are approved.
Later chapter rules remain open.

1. Agree the realtime combat contract, branch canon, test seams, and acceptance
   scenarios; record relevant vocabulary and any consequential trade-off.
2. Build a Godot-editable realtime Arthur/Scar slice and verify feel, warning
   readability, Shift behavior, reset, and editor configuration before expansion.
3. Introduce Ker's opening and the village route, then integrate a representative
   ordinary encounter and Scar's required gate.
4. Implement agricultural inventory/shop transactions and the confirmed peaceful
   versus severe-injury consequences, including Ker's conditional encounter.
5. Extend the approved roster, balance/onboarding, and full chapter flow; perform
   separate standards/specification reviews, native/browser checks, and update
   Notion with implemented behavior and remaining work.

## First slice implementation record

The realtime Scar slice is implemented on `feature/realtime-scar`, replacing the
turn model rather than offering both. See [authoring](../combat-authoring.md) and
[verification/build evidence](../builds/itch-html5.md). Ten headless suites and
three normal-speed rendered journeys pass; a local Chromium playthrough reaches
victory and returns to the forest. Separate standards/specification reviews have
no outstanding required findings. The existing Notion dashboard and seven
subpages now reflect this approach while retaining history.

The staged chapter, missing content/art decisions, independent playtests, and
release work are not complete merely because this first slice passes.

### Dialogue omission corrected

The user correctly pointed out that today's dialogue had been left in planning
while yesterday's opening stayed playable. Ker's entire supplied verse below is
now the actual opening in `scenes/demo.tscn`, authored in
`resources/dialogue/ker_opening.tres`, with Ker's supplied idle art placed in the
village. The Resource preserves the exact text/whitespace; the dialogue box shows
eleven two-line pages with stanza boundaries. This replaces the Arthur/Field notes
opening, not merely documentation. E reveal/advance, touch Continue, compact m5x7
layout and exploration gating remain. No Raze/shop dialogue wording or full chapter
implementation is inferred from this correction.

## Supplied Ker opening

Preserve the supplied wording and verse breaks; no editorial rewrite is assumed.

```text
I'm Ker, I'm rare
I care for the village
Welcome to this passage
It's the first page

You dare, my dear friend?
It's nightmare and warfare
Don't compare your world and my world
This world is old and cold.



 If you get into my mind's gateway...
I'm sure you get away
If you resume you assume
you're in a museum


My creation is my grenade
i made or explode my inside
​And they say stay and stray
that way I slay
this way my light
bright my inside

My amateur homie
Has field only
His name Raze and he has craze
Call him lazy, a few crazy and wavy
```
