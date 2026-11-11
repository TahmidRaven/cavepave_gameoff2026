extends Control

signal return_requested(outcome: StringName)
signal tutorial_finished

@export_multiline var coaching_text := "Keep moving while you fire. Red tiles warn before Scar attacks.\nQ / E Shift your row; warnings and flying shots stay fixed."
@export_range(1.0, 60.0) var coaching_seconds := 12.0

var _running := false
var _coaching := false
var _focus_lost := false

@onready var _arena = $Arena
@onready var _menu: CenterContainer = $Menu
@onready var _resume: Button = %Resume
@onready var _guide: HBoxContainer = %Guide

func _ready() -> void:
	_arena.finished.connect(_on_finished)
	%Resume.pressed.connect(func(): set_paused(false))
	%Retry.pressed.connect(retry_encounter)
	%Leave.pressed.connect(request_return)
	%SkipGuide.pressed.connect(skip_tutorial)
	$GuideClock.timeout.connect(skip_tutorial)
	%GuideText.text = coaching_text
	_menu.hide()
	_guide.hide()
	if get_tree().current_scene == self:
		start_coached_battle()

func start_battle() -> void:
	_running = true
	_focus_lost = false
	_menu.hide()
	$GuideClock.paused = false
	if _coaching:
		$GuideClock.start(coaching_seconds)
	_arena.start()
	_update_hud()

func start_coached_battle() -> void:
	start_battle()
	_coaching = true
	_guide.show()
	$GuideClock.start(coaching_seconds)

func get_state() -> Dictionary:
	return _arena.get_state()

func get_tutorial_state() -> Dictionary:
	return {"active": _coaching}

func skip_tutorial() -> bool:
	if not _coaching:
		return false
	_coaching = false
	_guide.hide()
	$GuideClock.stop()
	tutorial_finished.emit()
	return true

func retry_encounter() -> bool:
	if not _running:
		return false
	start_battle()
	return true

func request_return() -> bool:
	if not _running:
		return false
	var outcome: StringName = get_state().outcome
	_running = false
	_arena.stop()
	_menu.hide()
	_coaching = false
	_guide.hide()
	$GuideClock.stop()
	return_requested.emit(outcome)
	return true

func set_paused(value: bool) -> void:
	if not _running or not get_state().outcome.is_empty():
		return
	_arena.set_suspended(value)
	$GuideClock.paused = value
	_menu.visible = value
	%MenuTitle.text = "PAUSED"
	%MenuDescription.text = "Combat is frozen. Release held controls before resuming."
	_resume.show()
	if value:
		_resume.grab_focus()
	else:
		get_viewport().gui_release_focus()

func _on_finished(outcome: StringName) -> void:
	skip_tutorial()
	%MenuTitle.text = "SCAR DISABLED" if outcome == &"victory" else "ARTHUR DOWN"
	%MenuDescription.text = "The field is quiet. Retry or return to the forest."
	_resume.hide()
	_menu.show()
	%Retry.grab_focus()
	_update_hud()

func _process(_delta: float) -> void:
	if _running:
		_update_hud()

func _update_hud() -> void:
	var state: Dictionary = get_state()
	var player: CombatFighter = $Arena/Fighters/Arthur
	var enemy: CombatFighter = $Arena/Fighters/Scar
	%ArthurHP.text = "%s  %d / %d" % [player.stats.display_name.to_upper(), state.arthur_hp, player.stats.max_hp]
	%ScarHP.text = "%s  %d / %d" % [enemy.stats.display_name.to_upper(), state.scar_hp, enemy.stats.max_hp]
	%ArthurBar.max_value = player.stats.max_hp
	%ArthurBar.value = state.arthur_hp
	%ScarBar.max_value = enemy.stats.max_hp
	%ScarBar.value = state.scar_hp
	%ShiftStatus.text = "Q / E  SHIFT READY" if state.shift_remaining <= 0 else "SHIFT  %.1fs" % state.shift_remaining
	if not state.warning.cells.is_empty():
		%Threat.text = "LANE SHOT  /  CHANGE ROW" if state.warning.kind == &"lane" else "COLUMN BLAST  /  SHIFT OR STEP"
	else:
		%Threat.text = "KEEP FIRING  /  KEEP MOVING" if state.outcome.is_empty() else ""

func _unhandled_input(event: InputEvent) -> void:
	if not _running or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"combat_pause") and not event.is_echo():
		if _focus_lost:
			_focus_lost = false
		set_paused(not get_state().suspended)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _running:
		_focus_lost = true
		set_paused(true)
	# Focus returning never resumes combat implicitly. The player chooses Resume.
