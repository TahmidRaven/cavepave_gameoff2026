# github_gameooff2026

Use **Godot 4.7.2 stable**. Open `project.godot` and press **F5** for the main
screen. **Play** begins Ker's opening; **Credits** shows the team and online
sources (Esc/Back returns); **Quit** exits desktop builds and is hidden on Web.
Follow the village path right, press **E** to enter the forest, approach Scar,
and press **E** again. F6 on `scenes/demo.tscn` still runs the journey directly.

The menu reuses the original title music; M/the music button mutes it and that
choice carries into the game. See [credits](CREDITS.md) for the exact user-supplied
five-person roster, imported asset creators, source links and license evidence.
During the full game, **Esc opens the same menu** from dialogue, exploration or
combat. **Resume** (or Esc again) continues the existing game; Credits/Back work
while progress is frozen. Esc from Credits goes back to the menu first. Mute
carries both ways and the menu/game tracks do not play over one another.
The large upper exploration text panel is removed. Only nearby interaction
prompts remain; music is controlled with M or the menu's music button. Combat's
essential HP/mana display is unchanged.

The village opens with **Ker on screen delivering the supplied verse**, with
only “It's the first page” removed by the user's later request—not the former
Arthur/Field notes placeholder. Press E to reveal/advance
its eleven compact pages. `resources/dialogue/ker_opening.tres` retains the
remaining wording, spacing and stanza breaks; presentation splits it into two-line
pages without changing that source.

Dialogue controls now sit in a bottom footer with `|` separators, below the
full-width centered conversation. Speaker/footer edges and continuation align;
the touch Continue button remains inside the compact dock. The fight's short
control line uses the same separators.
Exploration Arthur/Ker/Scar and entry/return positions sit one 50px ground tile
lower in the village/forest; combat-grid positions are unchanged.

## Reference-based Arthur versus Scar

The custom row-Shift design is **removed**, not retained as another mode. Combat
now follows the supplied [Saffron versus Serif clip](https://youtu.be/iEs6wmNmVs4):
realtime grid dodging, two loaded spell cards, mana, a randomized deck and shuffle.
Our characters, animation frames, music, m5x7 and exploration/dialogue remain.

| Context | Controls |
| --- | --- |
| Exploration | WASD/arrows walk, Shift runs, Space hops, E interacts |
| Dialogue | E reveals/advances; touch devices show Continue |
| Combat movement | WASD or arrows; orthogonal steps anywhere on the neutral 8×4 board |
| Spells | Q left slot / C right slot; pay the displayed mana cost |
| Weapon | Hold Space; free straight shots while moving or reloading |
| Shuffle | R; also automatic when the deck is exhausted |
| Menu / pause | Esc opens the menu and freezes play; Resume continues. Focus loss pauses combat until explicit Resume |
| Music | M anywhere; the music button is in the menu |
| Results | Retry or return to the forest; interact again to replay Scar |

This particular reference encounter allows **whole-board movement** and faces
inward by board half (right on the left half, left on the right half). No homing,
territory control, wrapping, Claim, Wait or row slide remains. Occupants and broken
tiles block movement. Cracked tiles break when left and recover over time.

The six-card kit contains **Echo Burst**, **Resolve**, **Bark Guard**, **Mend**,
**Sky Spark** and **Seed Bolt**. Burst fires one shot per spell cast so far; Resolve
adds battle-long damage to each spell hit. Casting the right slot moves the old
left card right; new draws load left. Empty slots retain their hotkeys. Failed
casts spend nothing. Shuffle discards the remaining hand, takes 2.5s initially
(+0.15s to 3s), and removes 40% of shield. The explicit **shuffle charm** kit
setting freezes world attacks, mana and reload time for one second, not movement
or casting; this represents the reference build's artifact, not universal shuffle.

Scar cycles through moving column charges, splitting cross rain, multi-row
travelling waves/pushes, vertical stakes and destructible seed-bomb chains. Targets
lock when announced. The fight uses a compact HUD without a coaching panel or
permanent card descriptions; hover a spell name for its details.
Retry resets HP, deck, mana, power, shield, terrain and all pending hazards. The
complete current hit batch resolves before outcomes; simultaneous KO is defeat.

First-miniboss tuning: Arthur/Scar **600/800 HP**, movement **0.10s**, free weapon
**2 damage / 0.15s**, mana **8 maximum / 1 per second**. All are editable Resources,
not measured reference timings or independently validated balance. This is not an
exact port of the video's seven upgraded spells, status catalog or final-boss story.

The arena uses free **CC0 pixel tiles and VFX**: Kenney's cave/dungeon floor,
kurohina's hit sparks and CptDrunkBear's explosions. Intact, cracked and broken
tiles have distinct textures; warnings keep their red outlines. See
[sources, licenses and derivatives](assets/external/combat_polish/README.md).
Scar's reduction from 2,000 to 800 HP changes the ideal free-weapon budget from
150s to 60s. Before Arthur's increase to 600 HP, scripted checks won in about
17–19s with the full kit and 74s with only the weapon (80/200 HP remaining).
Those are historical automated routes, not human balance approval.
With Arthur at 600 HP, observed headless runs took 20.27–20.67s full-kit
(600 HP remaining) or 74.08s weapon-only (480 HP remaining). A rendered full-kit
run took 23.48s. Random hands vary the route; human testing remains open.

## Edit in Godot

- `scenes/ui/main_screen.tscn`: native Play/Credits/Quit controls, scrollable
  credits/source links, original title music and the actual game PackedScene.
- `scenes/combat/battle.tscn`: compact card/HUD controls and pause/result menus.
- `scenes/combat/arena.tscn`: board rectangle, actor spawns, timers, projectile/bomb
  scenes, loadout and ordered pattern Resources.
- `resources/combat/`: layout/terrain, fighter stats, loadout and five patterns.
- `resources/combat/spells/`: card costs, effects, amounts, descriptions and colors.
- `resources/combat/presentation/` and `scenes/combat/effects/`: terrain textures,
  nonlooping pixel animations and bounded world/casting VFX layers.
- `scenes/characters/`: supplied AnimatedSprite2D frames and firing cues.
- `scenes/demo.tscn`: prototype HUD, music, spawns and typed dialogue Resources.

The arena exposes `start()`, `stop()`, `set_suspended()`, copied `get_state()`,
configuration diagnostics and the outcome signal. Native timers drive player
cooldowns and the enemy sequence; swept cardinal-grid projectile collision avoids
tunnelling independently of sprite size. Scene/resources/input/state remain the
supported test seams. Apply authoring changes between fights, not mid-encounter.

See [current contract](docs/plans/reference-combat.md),
[authoring](docs/combat-authoring.md), [tasks](TODO.md),
[tests](tests/README.md), and [asset provenance](assets/README.md).

## Scope and release

This is Ker's supplied opening plus the Scar combat replacement, not the complete
Abandoned Village. The village enemies/shops → mandatory Scar → Raze chapter route
still needs implementation beyond the existing prototype approach. Purchased produce offered before Raze combat
avoids both Raze and Ker fights; severely injuring Raze commits Ker without a
forgiveness option. Shops, inventory, other encounters, Raze/Ker fights and save
persistence are not implemented. The pink mantis remains an optional roaming elite.
Ker’s poem remains verbatim in the [chapter plan](docs/plans/abandoned-village-realtime.md).
No Haze/Raze or Lumenfly/mosquito identity is assumed.

The earlier coastal prototype remains in `scenes/main.tscn`. Rejected mechanics
remain only in historical plans, Git and preserved archives. Do not overwrite
`builds/demoV1.zip` or previous exports. The Web preset remains single-threaded
Compatibility HTML5. See [build notes](docs/builds/itch-html5.md). Hosted itch.io,
independent human balance/audio testing and asset redistribution rights remain
release work; a successful scripted playthrough/export does not establish them.
