extends Control

signal finished(outcome: StringName)

const HELD_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"combat_fire", &"shift_left", &"shift_right"]

@export var layout: ArenaLayout
@export var projectile_scene: PackedScene
@export_range(0.05, 10.0) var shift_cooldown := 1.5
@export var patterns: Array[AttackPattern] = []

var _territory: Array[int] = []
var _active := false
var _pattern_index := 0
var _warning_cells: Array[Vector2i] = []
var _warning_origin := Vector2i.ZERO
var _warning_direction := -1
var _warning_due := false
var _protection_remaining := 0.0
var _outcome: StringName = &""
var _suspended := false
var _blocked_actions: Array[StringName] = []

@onready var _player: CombatFighter = $Fighters/Arthur
@onready var _enemy: CombatFighter = $Fighters/Scar
@onready var _board = $Board
@onready var _move_clock: Timer = $MoveClock
@onready var _fire_clock: Timer = $FireClock
@onready var _shift_clock: Timer = $ShiftClock
@onready var _warning_clock: Timer = $WarningClock
@onready var _recovery_clock: Timer = $RecoveryClock
@onready var _blast_clock: Timer = $BlastClock

func _ready() -> void:
	_warning_clock.timeout.connect(func(): _warning_due = true)
	_recovery_clock.timeout.connect(_announce)

func start() -> bool:
	if not configuration_errors().is_empty():
		_active = false
		_clear_hazards()
		return false
	set_suspended(false)
	_block_held_inputs()
	_outcome = &""
	_territory = layout.initial_territory()
	_board.layout = layout
	_player.reset()
	_enemy.reset()
	_move_clock.stop()
	_fire_clock.stop()
	_shift_clock.stop()
	_warning_clock.stop()
	_recovery_clock.stop()
	_blast_clock.stop()
	_pattern_index = 0
	_warning_due = false
	_protection_remaining = 0.0
	_board.blast_cells.clear()
	_board.clear_shift()
	for projectile in $Projectiles.get_children():
		projectile.free()
	_active = true
	_announce()
	_sync_view()
	return true

func configuration_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if layout == null or layout.columns < 4 or layout.rows < 2 or layout.friendly_columns < 1 or layout.friendly_columns >= layout.columns:
		errors.append("Use a board of at least 4×2 with two nonempty territories.")
		return errors
	var occupied: Array[Vector2i] = []
	for fighter: CombatFighter in [_player, _enemy]:
		if not layout.contains(fighter.spawn_cell) or occupied.has(fighter.spawn_cell):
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
	if shift_cooldown <= 0:
		errors.append("Use a positive Shift cooldown.")
	for pattern in patterns:
		if pattern == null or pattern.warning_seconds <= 0 or pattern.recovery_seconds <= 0 or pattern.projectile_speed <= 0 or pattern.column_count < 1:
			errors.append("Attack patterns need positive warnings, recovery, speed, and width.")
	return errors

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
	var projectiles: Array[Dictionary] = []
	for projectile: CombatProjectile in $Projectiles.get_children():
		projectiles.append(projectile.snapshot())
	return {"arthur": _player.cell, "scar": _enemy.cell,
		"arthur_hp": _player.hp, "scar_hp": _enemy.hp,
		"arthur_name": _player.stats.display_name if _player.stats != null else "Arthur",
		"scar_name": _enemy.stats.display_name if _enemy.stats != null else "Scar",
		"arthur_max_hp": _player.stats.max_hp if _player.stats != null else 0,
		"scar_max_hp": _enemy.stats.max_hp if _enemy.stats != null else 0,
		"territory": _territory.duplicate(), "columns": layout.columns if layout != null else 0,
		"rows": layout.rows if layout != null else 0,
		"projectiles": projectiles, "facing": _player.facing,
		"shift_remaining": _shift_clock.time_left,
		"outcome": _outcome, "suspended": _suspended,
		"warning": {"cells": _warning_cells.duplicate(),
			"kind": patterns[_pattern_index].kind() if not _warning_cells.is_empty() else &"",
			"remaining": _warning_clock.time_left}}

func _physics_process(delta: float) -> void:
	if not _active or _suspended:
		return
	# Observe every release before selecting a direction: priority/cooldown must
	# never hide the release of another transition-blocked control.
	for action in _blocked_actions.duplicate():
		if not Input.is_action_pressed(action):
			_blocked_actions.erase(action)
	_protection_remaining = maxf(0.0, _protection_remaining - delta)
	if _shift_clock.is_stopped():
		if _pressed(&"shift_left") and Input.is_action_just_pressed(&"shift_left"):
			_shift(-1)
		elif _pressed(&"shift_right") and Input.is_action_just_pressed(&"shift_right"):
			_shift(1)
	var direction := Vector2i.ZERO
	for action in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		if _pressed(action):
			direction = {&"move_left": Vector2i.LEFT, &"move_right": Vector2i.RIGHT,
				&"move_up": Vector2i.UP, &"move_down": Vector2i.DOWN}[action]
			break
	if direction != Vector2i.ZERO and _move_clock.is_stopped():
		var target := _player.cell + direction
		if layout.contains(target) and target != _enemy.cell and _territory[target.y * layout.columns + target.x] == _player.team:
			_player.cell = target
		_move_clock.start(_player.stats.move_interval)
	if _pressed(&"combat_fire") and _fire_clock.is_stopped():
		if _player.cell.y == _enemy.cell.y:
			_player.face(signi(_enemy.cell.x - _player.cell.x))
		_launch(_player, _player.cell, _player.facing, _player.stats.shot_damage, _player.stats.projectile_speed)
		_player.shoot(_player.stats.fire_interval)
		_fire_clock.start(_player.stats.fire_interval)
	for projectile: CombatProjectile in $Projectiles.get_children():
		var hit := projectile.advance(delta, [_player, _enemy])
		if hit != null:
			_damage(hit, projectile.damage)
			projectile.free()
		elif projectile.grid_position.x < -0.5 or projectile.grid_position.x > layout.columns - 0.5:
			projectile.free()
	if _warning_due:
		_fire_pattern()
	if _blast_clock.is_stopped():
		_board.blast_cells.clear()
	# The complete physics hit batch resolves before deciding either outcome.
	if _player.hp <= 0 or _enemy.hp <= 0:
		_outcome = &"defeat" if _player.hp <= 0 else &"victory"
		stop()
		finished.emit(_outcome)
	_sync_view()

func _clear_hazards() -> void:
	for timer: Timer in [_move_clock, _fire_clock, _shift_clock, _warning_clock, _recovery_clock, _blast_clock]:
		timer.stop()
	_warning_due = false
	_warning_cells.clear()
	_board.blast_cells.clear()
	_board.clear_shift()
	for projectile in $Projectiles.get_children():
		projectile.free()
	_board.queue_redraw()

func _announce() -> void:
	if not _active or patterns.is_empty():
		return
	var pattern := patterns[_pattern_index]
	_warning_cells = pattern.target_cells(_player.cell, layout)
	_warning_origin = Vector2i(_enemy.cell.x, _player.cell.y)
	_warning_direction = -1 if _player.cell.x < _enemy.cell.x else 1
	_warning_clock.start(pattern.warning_seconds)
	_enemy.face(_warning_direction)
	_enemy.prepare(pattern.warning_seconds)

func _fire_pattern() -> void:
	_warning_due = false
	var pattern := patterns[_pattern_index]
	_enemy.shoot(pattern.recovery_seconds)
	if pattern.shape == AttackPattern.Shape.LANE_PROJECTILE:
		_launch(_enemy, _warning_origin, _warning_direction, pattern.damage, pattern.projectile_speed)
	else:
		if _warning_cells.has(_player.cell):
			_damage(_player, pattern.damage)
		_board.blast_cells = _warning_cells.duplicate()
		_blast_clock.start(0.18)
	_warning_cells.clear()
	_recovery_clock.start(pattern.recovery_seconds)
	_pattern_index = wrapi(_pattern_index + 1, 0, patterns.size())

func _damage(fighter: CombatFighter, amount: int) -> void:
	if fighter == _player:
		if _protection_remaining > 0.0:
			return
		_protection_remaining = _player.stats.hit_protection
	fighter.take_hit(amount)

func _shift(direction: int) -> void:
	var row := _player.cell.y
	var previous := _territory.duplicate()
	for column in range(layout.columns):
		_territory[row * layout.columns + wrapi(column + direction, 0, layout.columns)] = previous[row * layout.columns + column]
	for fighter: CombatFighter in [_player, _enemy]:
		if fighter.cell.y == row:
			fighter.cell.x = wrapi(fighter.cell.x + direction, 0, layout.columns)
	_shift_clock.start(shift_cooldown)
	_board.animate_shift(row, direction)

func _launch(source: CombatFighter, origin: Vector2i, direction: int, damage: int, speed: float) -> void:
	var projectile: CombatProjectile = projectile_scene.instantiate()
	projectile.grid_position = Vector2(origin)
	projectile.direction = direction
	projectile.damage = damage
	projectile.speed = speed
	projectile.team = source.team
	if source.team != _player.team:
		projectile.color = Color("ff756c")
	$Projectiles.add_child(projectile)

func _sync_view() -> void:
	_board.territory = _territory
	_board.warning_cells = _warning_cells
	_board.warning_progress = 1.0 - _warning_clock.time_left / patterns[_pattern_index].warning_seconds if not _warning_clock.is_stopped() else 0.0
	_board.queue_redraw()
	_player.position = _board.fighter_center(_player.cell)
	_enemy.position = _board.fighter_center(_enemy.cell)
	for projectile: CombatProjectile in $Projectiles.get_children():
		projectile.position = _board.cell_center(projectile.grid_position) - Vector2(0, _board.cell_size().y * 0.35)
