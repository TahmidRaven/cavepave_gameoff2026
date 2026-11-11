# Realtime combat authoring

## A small encounter, not a second combat framework

Open `scenes/combat/arena.tscn`. The first slice contains Arthur and Scar. Their
stats and spawn cells belong to the Fighter nodes; their visual children instance
ordinary actor scenes. Scar's AI remains stationary except when carried by Shift.
This does not yet provide an editor for arbitrary enemy AI or the complete biome.

### Tuning without script edits

1. Select Arthur or Scar, expand **Stats**, and change HP, shot damage, fire/move
   intervals, projectile speed, or hit protection. Use **Make Unique** before
   changing shared stats for a different encounter.
2. Edit **Spawn Cell** in grid coordinates, not pixel positions. Default Arthur
   is `(1,2)`, Scar `(6,2)`, zero-based.
3. Select Arena and expand **Layout** to change columns, rows, or initial friendly
   columns. A 6×3 board is supported when both spawns are updated accordingly.
   Move/resize Board to change the pixel layout; actors/projectiles derive positions.
4. Edit the **Patterns** array to reorder or repeat `scar_lane.tres` and
   `scar_columns.tres`. Each resource owns shape, warning duration, damage,
   projectile speed, column width, and recovery. Column targeting begins at Arthur's
   announced column and extends right, wrapping at the edge.
5. Arena owns the shared **Shift Cooldown**. Board owns the short visual slide
   duration; changing that duration never delays a legal command.
6. Run through `scenes/demo.tscn`, or press **F6** on `battle.tscn` for the duel alone.
   Authoring changes take effect on the next `start()`; mid-fight resource mutation
   is unsupported. `configuration_errors()` explains invalid dimensions, spawns,
   stats/timing, and missing projectile resources; `start()` returns false on them.

The resources and scenes are the supported tuning seam. Extending the set of
attack shapes requires a deliberately designed code change, not display-name
checks in a controller. The separate native Resources expose actual content
variation without adding speculative card, inventory, or general enemy managers.

## Presentation and conversation

- Battle HUD, guide, and pause/result menus are containers and controls in
  `battle.tscn`. The battle controller only binds state/input to those nodes.
- Actor sprites, anchors, SpriteFrames, and firing cues are in the actor scenes.
  Frames, duplicates, transparency, and their original numeric order are retained.
  Firing/preparation playback is scaled to the configured interval, never awaited
  by the combat rules.
- Dialogue uses the container layout in `scenes/ui/dialogue_box.tscn` and typed
  `DialogueLine` resources on `demo.tscn`. E reveals, then advances; Continue is
  available on touch. The compact body remains centered and the exploration hint
  stays white. The existing village/forest path is still prototype entry content.

## Rule ordering

Each physics tick accepts available input, moves existing projectiles, resolves
the pending enemy hit, then determines the outcome after that hit batch. A
simultaneous knockout is defeat. A projectile sweeps its segment in grid space,
hits the first opposing fighter once, and is removed. There is no homing or pointer
aim. Once announced, warning cells, lane origin, and lane direction stay locked,
even if Shift later carries Scar.

Godot Timer nodes own cooldowns and enemy warning/recovery clocks. Suspension
disables processing for the entire arena subtree, freezing timers, projectiles,
animations, and tweens together. Focus restoration does not resume automatically.
Start/resume suppresses controls that were held at the transition until release.
Neither firing nor the row-slide presentation blocks movement or pauses the clock.
`FocusGuard` uses native Window/application events and Godot's JavaScriptBridge
for Web blur/hidden-document events; browser listeners are removed on exit. This
covers the Web runtime's missed initial native focus transition without requiring
a custom export shell or an engine fork.

## Verification limits

Tests cover scene/input/state, authored resource variations, encounter flow, and
rendered layout. The scripted production-default playthrough is a repeatable
regression, not an independent human balance/newcomer playtest. The complete biome,
mobile combat controls, save persistence, final effects/audio approval, and asset
redistribution permissions are outside this slice's sign-off.
