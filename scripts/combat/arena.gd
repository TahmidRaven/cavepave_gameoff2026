extends Control

signal finished(outcome: StringName)

const HELD_ACTIONS: Array[StringName] = [&"combat_left", &"combat_right", &"combat_up", &"combat_down", &"combat_fire", &"cast_left", &"cast_right", &"combat_shuffle"]

@export var layout: ArenaLayout
@export var projectile_scene: PackedScene
@export var bomb_scene: PackedScene
@export var loadout: SpellLoadout
@export var patterns: Array[AttackPattern] = []

var _active := false
var _protection_remaining := 0.0
var _outcome: StringName = &""
var _suspended := false
var _blocked_actions: Array[StringName] = []
var _spell_power := 0
var _pending_shots: Array[Dictionary] = []
var _shield := 0
var _chrono_remaining := 0.0
var _cracked: Array[Vector2i] = []
var _broken: Dictionary[Vector2i, float] = {}

@onready var _player: CombatFighter = $Fighters/Arthur
@onready var _enemy: CombatFighter = $Fighters/Scar
@onready var _board = $Board
@onready var _deck: SpellDeck = $Deck
@onready var _sequence = $EnemySequence
@onready var _effects = $Effects
@onready var _move_clock: Timer = $MoveClock
@onready var _fire_clock: Timer = $FireClock
@onready var _blast_clock: Timer = $BlastClock

func _ready() -> void:
	_deck.spell_cast.connect(_cast_spell)
	_deck.shuffle_started.connect(_on_shuffle)
	_sequence.impact.connect(_fire_pattern)
	_sequence.windup.connect(func(seconds: float): _enemy.prepare(seconds))

func start() -> bool:
	if not configuration_errors().is_empty():
		_active = false
		_clear_hazards()
		return false
	set_suspended(false)
	_block_held_inputs()
	_outcome = &""
	_board.layout = layout
	_cracked.assign(layout.cracked_cells)
	_broken.clear()
	for cell in layout.broken_cells:
		_broken[cell] = layout.repair_seconds
	_player.reset()
	_enemy.reset()
	_spell_power = 0
	_shield = 0
	_chrono_remaining = 0.0
	_set_world_paused(false)
	_pending_shots.clear()
	_effects.clear()
	_deck.reset(loadout)
	_move_clock.stop()
	_fire_clock.stop()
	_blast_clock.stop()
	_protection_remaining = 0.0
	_board.blast_cells.clear()
	for projectile in $Projectiles.get_children():
		projectile.free()
	for bomb in $Bombs.get_children():
		bomb.free()
	_active = true
	_sequence.start(patterns, layout, _player.cell, _enemy.cell)
	_sync_view()
	return true

func configuration_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if loadout == null:
		errors.append("Assign a spell loadout.")
	else:
		errors.append_array(loadout.configuration_errors())
	if layout == null or layout.columns < 4 or layout.rows < 2:
		errors.append("Use a board of at least 4×2.")
		return errors
	var occupied: Array[Vector2i] = []
	if layout.repair_seconds <= 0:
		errors.append("Use a positive tile repair time.")
	for cell in layout.cracked_cells + layout.broken_cells:
		if not layout.contains(cell):
			errors.append("Damaged terrain must be inside the board.")
	for fighter: CombatFighter in [_player, _enemy]:
		if not layout.contains(fighter.spawn_cell) or occupied.has(fighter.spawn_cell) or layout.broken_cells.has(fighter.spawn_cell):
			errors.append("%s needs an unoccupied spawn inside the arena." % fighter.name)
		occupied.append(fighter.spawn_cell)
		if fighter.stats == null or fighter.stats.max_hp < 1 or fighter.stats.move_interval <= 0 or fighter.stats.fire_interval <= 0 or fighter.stats.projectile_speed <= 0:
			errors.append("%s needs valid stats and positive timing/speed." % fighter.name)
	if projectile_scene == null or not projectile_scene.can_instantiate():
		errors.append("Assign a CombatProjectile scene.")
	else:
		var candidate := projectile_scene.instantiate()
		if not candidate is CombatProjectile:
			errors.append("Projectile scene must have a CombatProjectile root.")
		candidate.free()
	for pattern in patterns:
		if pattern == null:
			errors.append("Assign nonempty attack patterns.")
		else:
			errors.append_array(pattern.configuration_errors())
	if bomb_scene == null or not bomb_scene.can_instantiate():
		errors.append("Assign a CombatBomb scene.")
	else:
		var candidate := bomb_scene.instantiate()
		if not candidate is CombatBomb:
			errors.append("Bomb scene must have a CombatBomb root.")
		candidate.free()
	return errors

func presentation_errors() -> PackedStringArray:
	return _effects.configuration_errors()

func stop() -> void:
	_active = false
	_clear_hazards()

func set_suspended(value: bool) -> void:
	_suspended = value
	process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	if not value:
		_block_held_inputs()

func _block_held_inputs() -> void:
	_blocked_actions.clear()
	for action in HELD_ACTIONS:
		if Input.is_action_pressed(action):
			_blocked_actions.append(action)

func _pressed(action: StringName) -> bool:
	return not _blocked_actions.has(action) and Input.is_action_pressed(action)

func get_state() -> Dictionary:
	var bombs: Array[Dictionary] = []
	for bomb: CombatBomb in $Bombs.get_children():
		bombs.append(bomb.snapshot())
	var projectiles: Array[Dictionary] = []
	for projectile: CombatProjectile in $Projectiles.get_children():
		projectiles.append(projectile.snapshot())
	return {"arthur": _player.cell, "scar": _enemy.cell,
		"arthur_hp": _player.hp, "scar_hp": _enemy.hp,
		"arthur_name": _player.stats.display_name if _player.stats != null else "Arthur",
		"scar_name": _enemy.stats.display_name if _enemy.stats != null else "Scar",
		"arthur_max_hp": _player.stats.max_hp if _player.stats != null else 0,
		"scar_max_hp": _enemy.stats.max_hp if _enemy.stats != null else 0,
		"columns": layout.columns if layout != null else 0,
		"rows": layout.rows if layout != null else 0,
		"projectiles": projectiles, "facing": _player.facing,
		"deck": _deck.get_state(),
		"spell_power": _spell_power, "pending_shots": _pending_shots.size(),
		"shield": _shield, "chrono_remaining": _chrono_remaining,
		"cracked": _cracked.duplicate(), "broken": _broken.keys(),
		"bombs": bombs,
		"outcome": _outcome, "suspended": _suspended,
		"warning": _sequence.get_state()}

func _physics_process(delta: float) -> void:
	if not _active or _suspended:
		return
	# Observe every release before selecting a direction: priority/cooldown must
	# never hide the release of another transition-blocked control.
	for action in _blocked_actions.duplicate():
		if not Input.is_action_pressed(action):
			_blocked_actions.erase(action)
	_protection_remaining = maxf(0.0, _protection_remaining - delta)
	_chrono_remaining = maxf(0.0, _chrono_remaining - delta)
	_set_world_paused(_chrono_remaining > 0)
	var direction := Vector2i.ZERO
	for action in [&"combat_left", &"combat_right", &"combat_up", &"combat_down"]:
		if _pressed(action):
			direction = {&"combat_left": Vector2i.LEFT, &"combat_right": Vector2i.RIGHT,
				&"combat_up": Vector2i.UP, &"combat_down": Vector2i.DOWN}[action]
			break
	if direction != Vector2i.ZERO and _move_clock.is_stopped():
		_move_fighter(_player, _player.cell + direction)
		_move_clock.start(_player.stats.move_interval)
	_player.face(1 if _player.cell.x < layout.columns / 2.0 else -1)
	for slot in range(2):
		var action: StringName = &"cast_left" if slot == 0 else &"cast_right"
		if _pressed(action) and Input.is_action_just_pressed(action):
			_deck.cast_slot(slot)
	if _pressed(&"combat_shuffle") and Input.is_action_just_pressed(&"combat_shuffle"):
		_deck.shuffle()
	var world_delta := 0.0 if _chrono_remaining > 0 else delta
	_deck.advance(world_delta)
	for cell: Vector2i in _broken.keys():
		_broken[cell] -= world_delta
		if _broken[cell] <= 0:
			_broken.erase(cell)
	for shot in _pending_shots.duplicate():
		shot.remaining -= delta
		if shot.remaining <= 0:
			_launch(_player, _player.cell, _player.facing, shot.damage, shot.speed, shot.color)
			_pending_shots.erase(shot)
	if _pressed(&"combat_fire") and _fire_clock.is_stopped():
		_launch(_player, _player.cell, _player.facing, _player.stats.shot_damage, _player.stats.projectile_speed)
		_player.shoot(_player.stats.fire_interval)
		_fire_clock.start(_player.stats.fire_interval)
	for projectile: CombatProjectile in $Projectiles.get_children():
		if world_delta <= 0:
			continue
		var targets: Array[Node2D] = [_player, _enemy]
		targets.append_array($Bombs.get_children())
		var hit := projectile.advance(world_delta, targets)
		if hit != null:
			_damage(hit, projectile.damage)
			projectile.free()
		elif projectile.grid_position.x < -0.5 or projectile.grid_position.x > layout.columns - 0.5 or projectile.grid_position.y < -0.5 or projectile.grid_position.y > layout.rows - 0.5:
			projectile.free()
	if world_delta > 0:
		_sequence.resolve_due()
		_sequence.prepare_next(_player.cell, _enemy.cell)
	if _blast_clock.is_stopped():
		_board.blast_cells.clear()
	# The complete physics hit batch resolves before deciding either outcome.
	if _player.hp <= 0 or _enemy.hp <= 0:
		_outcome = &"defeat" if _player.hp <= 0 else &"victory"
		stop()
		finished.emit(_outcome)
	_sync_view()

func _clear_hazards() -> void:
	_effects.clear()
	_pending_shots.clear()
	_sequence.stop()
	for timer: Timer in [_move_clock, _fire_clock, _blast_clock]:
		timer.stop()
	_board.blast_cells.clear()
	for projectile in $Projectiles.get_children():
		projectile.free()
	for bomb in $Bombs.get_children():
		bomb.free()
	_board.queue_redraw()

func _fire_pattern(step: Dictionary, pattern: AttackPattern) -> void:
	_enemy.shoot(pattern.recovery_seconds)
	if step.has("shots"):
		var push: Vector2i = step.get("push", Vector2i.ZERO)
		var axis := Vector2i(signi(push.x), signi(push.y))
		for index in range(absi(push.x) + absi(push.y)):
			if not _move_fighter(_player, _player.cell + axis):
				break
		for shot: Dictionary in step.shots:
			_launch_vector(_enemy.team, shot.origin, shot.direction, pattern.damage, pattern.projectile_speed, Color("ff756c"))
	elif not step.has("spawn_bombs") and not step.has("detonate") and step.cells.has(_player.cell):
		_damage(_player, pattern.damage)
	if step.has("spawn_bombs"):
		for cell: Vector2i in step.spawn_bombs:
			if cell == _player.cell or cell == _enemy.cell or _bomb_at(cell) != null:
				continue
			var bomb: CombatBomb = bomb_scene.instantiate()
			bomb.cell = cell
			bomb.hp = pattern.bomb_hp
			bomb.damage = pattern.damage
			bomb.projectile_speed = pattern.projectile_speed
			$Bombs.add_child(bomb)
	elif step.has("detonate"):
		var bomb := _bomb_at(step.detonate)
		if bomb != null:
			_damage(bomb, bomb.hp)
	else:
		for bomb: CombatBomb in $Bombs.get_children():
			if not step.has("shots") and step.cells.has(bomb.cell):
				_damage(bomb, pattern.damage)
	if not step.has("shots") and not step.has("spawn_bombs"):
		_board.blast_cells.assign(step.cells)
		if not step.has("detonate"):
			for cell: Vector2i in step.cells:
				_effects.spark(_board.cell_center(Vector2(cell)) - Vector2(0, _board.cell_size().y * 0.2), Color("ffad83"), 1.1)
	if pattern.cracks_tiles:
		for cell: Vector2i in step.cells:
			if not _broken.has(cell) and not _cracked.has(cell):
				_cracked.append(cell)
	_blast_clock.start(0.18)
	if step.has("move"):
		var landing: Vector2i = step.move
		if landing == _player.cell:
			landing.y = wrapi(landing.y + 1, 0, layout.rows)
		_move_fighter(_enemy, landing)
		_enemy.face(-1 if _player.cell.x < _enemy.cell.x else 1)

func _damage(fighter: Node2D, amount: int) -> void:
	if fighter == _player:
		if _protection_remaining > 0.0:
			return
		_protection_remaining = _player.stats.hit_protection
		var absorbed := mini(_shield, amount)
		_shield -= absorbed
		amount -= absorbed
		if absorbed > 0:
			_effects.spark(_board.fighter_center(fighter.cell) - Vector2(0, 40), Color("77ccff"), 2.0)
	if amount > 0:
		fighter.take_hit(amount)
		_effects.spark(_board.fighter_center(fighter.cell) - Vector2(0, 40), Color("ffc677"), 2.0)
	if fighter is CombatBomb and fighter.hp == 0:
		_effects.explode(_board.cell_center(Vector2(fighter.cell)) - Vector2(0, _board.cell_size().y * 0.2))
		for axis in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			_launch_vector(-1, Vector2(fighter.cell), axis, fighter.damage, fighter.projectile_speed, Color("f5c875"))
		fighter.free()

func _bomb_at(cell: Vector2i) -> CombatBomb:
	for bomb: CombatBomb in $Bombs.get_children():
		if bomb.cell == cell:
			return bomb
	return null

func _leave_tile(cell: Vector2i) -> void:
	if _cracked.has(cell):
		_cracked.erase(cell)
		_broken[cell] = layout.repair_seconds
		_effects.spark(_board.cell_center(Vector2(cell)) - Vector2(0, _board.cell_size().y * 0.2), Color("c0b4a3"), 3.0)

func _move_fighter(fighter: CombatFighter, target: Vector2i) -> bool:
	var other := _enemy if fighter == _player else _player
	if not layout.contains(target) or target == other.cell or _broken.has(target) or _bomb_at(target) != null:
		return false
	if target != fighter.cell:
		_leave_tile(fighter.cell)
		fighter.cell = target
	if fighter == _player:
		_player.face(1 if target.x < layout.columns / 2.0 else -1)
	return true

func _on_shuffle() -> void:
	_shield = floori(_shield * (1.0 - loadout.shuffle_shield_loss))
	_chrono_remaining = loadout.shuffle_freeze_seconds
	_set_world_paused(_chrono_remaining > 0)

func _set_world_paused(value: bool) -> void:
	_sequence.set_frozen(value)
	_blast_clock.paused = value
	_effects.set_world_frozen(value)

func _cast_spell(card: SpellCard, cast_count: int) -> void:
	_player.shoot(_player.stats.fire_interval)
	_effects.spark(_board.fighter_center(_player.cell) - Vector2(0, 40), card.color, 2.0, false)
	match card.effect:
		SpellCard.Effect.POWER:
			_spell_power += card.amount
		SpellCard.Effect.SHIELD:
			_shield += card.amount
		SpellCard.Effect.HEAL:
			_player.hp = mini(_player.stats.max_hp, _player.hp + card.amount)
		SpellCard.Effect.STRIKE:
			var cell := _player.cell + Vector2i(_player.facing * card.forward_tiles, 0)
			if layout.contains(cell):
				_board.blast_cells.assign([cell])
				_effects.spark(_board.cell_center(Vector2(cell)) - Vector2(0, _board.cell_size().y * 0.2), card.color, 2.5, false)
				_blast_clock.start(0.18)
				if _enemy.cell == cell:
					_damage(_enemy, card.amount + _spell_power)
				var bomb := _bomb_at(cell)
				if bomb != null:
					_damage(bomb, card.amount + _spell_power)
		SpellCard.Effect.BOLT, SpellCard.Effect.BURST:
			var count := cast_count if card.effect == SpellCard.Effect.BURST else 1
			for index in range(count):
				_pending_shots.append({"remaining": index * card.shot_interval,
					"damage": card.amount + _spell_power, "speed": card.projectile_speed, "color": card.color})

func _launch(source: CombatFighter, origin: Vector2i, direction: int, damage: int, speed: float, color := Color("ffe3a1")) -> void:
	_launch_vector(source.team, Vector2(origin), Vector2i(direction, 0), damage, speed, color)

func _launch_vector(team: int, origin: Vector2, direction: Vector2i, damage: int, speed: float, color: Color) -> void:
	var projectile: CombatProjectile = projectile_scene.instantiate()
	projectile.grid_position = origin
	projectile.direction = direction
	projectile.damage = damage
	projectile.speed = speed
	projectile.team = team
	projectile.color = color
	$Projectiles.add_child(projectile)

func _sync_view() -> void:
	_player.face(1 if _player.cell.x < layout.columns / 2.0 else -1)
	var warning: Dictionary = _sequence.get_state()
	_board.warning_cells = warning.cells
	_board.warning_progress = warning.progress
	_board.cracked_cells = _cracked
	_board.broken_cells.assign(_broken.keys())
	_board.queue_redraw()
	_player.position = _board.fighter_center(_player.cell)
	_enemy.position = _board.fighter_center(_enemy.cell)
	for bomb: CombatBomb in $Bombs.get_children():
		bomb.position = _board.cell_center(Vector2(bomb.cell)) - Vector2(0, _board.cell_size().y * 0.2)
	for projectile: CombatProjectile in $Projectiles.get_children():
		projectile.position = _board.cell_center(projectile.grid_position) - Vector2(0, _board.cell_size().y * 0.35)
