extends Node

signal impact(step: Dictionary, pattern: AttackPattern)
signal windup(seconds: float)

var _patterns: Array[AttackPattern] = []
var _layout: ArenaLayout
var _steps: Array[Dictionary] = []
var _pattern_index := 0
var _step_index := 0
var _due := false
var _recovering := false
var _needs_begin := false
var _active := false

@onready var _clock: Timer = $Clock

func _ready() -> void:
	_clock.timeout.connect(_on_timeout)

func start(patterns: Array[AttackPattern], layout: ArenaLayout, target: Vector2i, origin: Vector2i) -> void:
	stop()
	_patterns = patterns
	_layout = layout
	_pattern_index = 0
	_active = not patterns.is_empty()
	_needs_begin = _active
	prepare_next(target, origin)

func stop() -> void:
	_active = false
	_due = false
	_needs_begin = false
	_recovering = false
	_steps.clear()
	_clock.stop()
	_clock.paused = false

func set_frozen(value: bool) -> void:
	_clock.paused = value

func prepare_next(target: Vector2i, origin: Vector2i) -> void:
	if not _active or not _needs_begin:
		return
	_needs_begin = false
	_steps = _patterns[_pattern_index].build_steps(target, origin, _layout)
	_step_index = 0
	_announce()

func resolve_due() -> void:
	if not _active or not _due:
		return
	_due = false
	var pattern := _patterns[_pattern_index]
	impact.emit(_steps[_step_index], pattern)
	_step_index += 1
	if _step_index < _steps.size():
		_announce()
	else:
		_steps.clear()
		_recovering = true
		_clock.start(pattern.recovery_seconds)

func get_state() -> Dictionary:
	var cells: Array[Vector2i] = []
	if not _steps.is_empty():
		cells.assign(_steps[_step_index].cells)
	var seconds := 1.0
	if _active:
		seconds = _patterns[_pattern_index].warning_seconds if _step_index == 0 else _patterns[_pattern_index].step_seconds
	return {"cells": cells, "kind": _patterns[_pattern_index].kind() if _active else &"",
		"remaining": _clock.time_left if not _recovering else 0.0,
		"progress": 1.0 - _clock.time_left / seconds if not cells.is_empty() else 0.0}

func _announce() -> void:
	if _steps.is_empty():
		_recovering = true
		_clock.start(_patterns[_pattern_index].recovery_seconds)
		return
	var pattern := _patterns[_pattern_index]
	var seconds := pattern.warning_seconds if _step_index == 0 else pattern.step_seconds
	_clock.start(seconds)
	windup.emit(seconds)

func _on_timeout() -> void:
	if _recovering:
		_recovering = false
		_pattern_index = wrapi(_pattern_index + 1, 0, _patterns.size())
		_needs_begin = true
	else:
		_due = true
