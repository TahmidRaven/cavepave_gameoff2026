# Godot tests

Run with the Godot executable on PATH:

```sh
godot --headless --path . --script res://tests/characters/test_arthur_controller.gd
godot --headless --path . --script res://tests/characters/test_animation_imports.gd
godot --headless --path . --script res://tests/characters/test_demo_assets.gd
godot --headless --path . --script res://tests/combat/test_battle_rules.gd
godot --headless --path . --script res://tests/combat/test_battle_preview.gd
godot --headless --path . --script res://tests/combat/test_action_feedback.gd
godot --headless --path . --script res://tests/world/test_demo_flow.gd
godot --headless --path . --script res://tests/world/test_tutorial_flow.gd
```

The in-engine test runs Main and verifies Arthur's complete input/state lifecycle,
animation playback, movement speed and facing, top-down jumping and landing,
double-jump prevention, world bounds, and separation from camera controls. It
advances through engine physics frames, without wall-clock sleeps or mocks.

The animation import test verifies Arthur, Haze, and Ker resources, source frame
ranges and order, image dimensions/transparency, and looping modes.

The demo asset suite checks Arthur ranged and Scar action resources, playback
completion, and firing cues. The battle-command suite covers movement, Claim,
row wrapping, ownership/occupancy, fixed warnings, both outcomes, invalid inputs,
snapshot isolation, and full reset, including a worked winning route.

The command-preview suite checks non-mutating damage forecasts, safe movement,
wrapping, invalid actions, and lethal shots that cancel retaliation. The action-
feedback suite checks hidden Claim, exact Safe/damage text, selection versus
confirmation, cancel, switching actions, repeated keys, and invalid confirmations.
Its rendered run also selects Shift directions with real pointer events and
checks both dangerous and safe previews against the confirmed outcome.
It also checks the idle text budget, a single consequence label, just two Shift
direction choices, selecting other rows on the board, stale-row confirmation
clearing, and state isolation/cancellation during the looping slide preview.
Rendered coaching captures show the stationary SHOT strips before and after the
preview slides a complete row. These checks do not prove newcomer comprehension.

The demo-flow suite runs the actual village/forest/dialogue/battle scenes with
real physics, animation playback, and keyboard/mouse events. It covers mode
gating, dialogue reveal/advance, supplied music/mute, Shift preview cancellation,
defeat, retry, victory, replay, and return to the forest. It does not prove
artistic quality, speaker output, balance, redistribution rights, or exports.
Visible controls are checked inside the dialogue panel and absent during village/
forest exploration and battle, including aftermath reopening/closing. Rendered
ground-patch comparisons verify continuity beneath the dock in each zone and on
village/forest re-entry, so a village-road band cannot remain in the forest.
The visible dialogue body uses center paragraph alignment; victory return checks
the exact "Shifting the battlefield" wording and captures the revealed line.
Transition prompts explicitly say Press E at both area exits and Scar, and are
absent between interaction points and once the conversation starts.

Keyboard dialogue uses E only; Enter/Space are checked not to advance it. The
rendered run additionally sends real screen-touch events to reveal/advance/end
dialogue through the Continue button, including protection against double advance.
GUI touch checks require a real display backend and are skipped in headless mode;
they do not establish packaged-phone compatibility or mobile exploration controls.

The tutorial-flow suite exercises Arthur's original dialogue and coaching inside
the actual encounter: movement, confirmed Attack, a single Shift, rejected off-
lesson commands, retry, abandonment/re-entry, and input gating. Finishing/skipping
coaching preserves real damage/rounds/positions, including a queued skip during
animation. The coached route wins without Move + Shift combinations.
It uses the same public encounter/command seams and real scenes as the demo suite.
Pass the screenshot folder to this script or `test_action_feedback.gd` as well
for coaching and consequence-confirmation captures.
It also checks the exact user-reviewed D2/D4 Field notes and D4's explicit newline;
rendered captures include both revised lines for clipping/readability review.

After adding resources, run `godot --headless --editor --path . --import` first.
Check its log for parser/resource errors even if Godot returns exit code zero.

To exercise rendering and save review screenshots, omit `--headless` and pass an
output folder (outside the repository) after `--`:

```sh
godot --path . --script res://tests/world/test_demo_flow.gd -- PATH_TO_SCREENSHOTS
```

The screenshot path is optional. Captures cover dialogue transparency, village,
forest, battle, preview, shifted rounds, defeat, and victory. The current demo
uses 1280 × 864: a 1280 × 720 playfield plus a compact 144-pixel ground/dialogue strip.
