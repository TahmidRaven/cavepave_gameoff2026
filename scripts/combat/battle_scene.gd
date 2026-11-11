extends Control

signal return_requested(outcome: StringName)

var _running := false
var _encounter_valid := false

@onready var _arena = $Arena
@onready var _menu: CenterContainer = $Menu
@onready var _resume: Button = %Resume

func _ready() -> void:
	$FocusGuard.focus_lost.connect(_on_focus_lost)
	_arena.finished.connect(_on_finished)
	%Resume.pressed.connect(func(): set_paused(false))
	%Retry.pressed.connect(retry_encounter)
	%Leave.pressed.connect(request_return)
	_menu.hide()
	if get_tree().current_scene == self:
		start_battle()

func start_battle() -> bool:
	_running = true
	_menu.hide()
	_encounter_valid = _arena.start()
	if not _encounter_valid:
		%MenuTitle.text = "ENCOUNTER CONFIGURATION"
		%MenuDescription.text = "\n".join(_arena.configuration_errors())
		_resume.hide()
		_menu.show()
		return false
	_update_hud()
	return true

func get_state() -> Dictionary:
	return _arena.get_state()

func retry_encounter() -> bool:
	if not _running:
		return false
	return start_battle()

func request_return() -> bool:
	if not _running:
		return false
	var outcome: StringName = get_state().outcome
	_running = false
	_arena.stop()
	_menu.hide()
	return_requested.emit(outcome)
	return true

func set_paused(value: bool) -> void:
	if not _running or not _encounter_valid or not get_state().outcome.is_empty():
		return
	_arena.set_suspended(value)
	_menu.visible = value
	%MenuTitle.text = "PAUSED"
	%MenuDescription.text = "Combat is frozen. Release held controls before resuming."
	_resume.show()
	if value:
		_resume.grab_focus()
	else:
		get_viewport().gui_release_focus()

func _on_finished(outcome: StringName) -> void:
	%MenuTitle.text = "SCAR DISABLED" if outcome == &"victory" else "ARTHUR DOWN"
	%MenuDescription.text = "The field is quiet. Retry or return to the forest."
	_resume.hide()
	_menu.show()
	%Retry.grab_focus()
	_update_hud()

func _process(_delta: float) -> void:
	if _running and _encounter_valid:
		_update_hud()

func _update_hud() -> void:
	var state: Dictionary = get_state()
	%ArthurHP.text = "%s  %d / %d" % [state.arthur_name.to_upper(), state.arthur_hp, state.arthur_max_hp]
	%ScarHP.text = "%s  %d / %d" % [state.scar_name.to_upper(), state.scar_hp, state.scar_max_hp]
	%ArthurBar.max_value = state.arthur_max_hp
	%ArthurBar.value = state.arthur_hp
	%ScarBar.max_value = state.scar_max_hp
	%ScarBar.value = state.scar_hp
	var deck: Dictionary = state.deck
	%DeckStatus.text = "MANA %.1f / %d" % [deck.mana, deck.max_mana]
	var buffs := PackedStringArray()
	if state.shield > 0:
		buffs.append("SHIELD %d" % state.shield)
	if state.spell_power > 0:
		buffs.append("POWER +%d" % state.spell_power)
	if not buffs.is_empty():
		%DeckStatus.text += "\n" + "  ".join(buffs)
	if deck.shuffle_remaining > 0:
		%DeckStatus.text += "\nRELOAD %.1fs" % deck.shuffle_remaining
	_update_card(%LeftSpell, "Q", 0, deck)
	_update_card(%RightSpell, "C", 1, deck)
	if state.chrono_remaining > 0:
		%Threat.text = "TIME STOP %.1fs" % state.chrono_remaining
	elif not state.warning.cells.is_empty():
		%Threat.text = {&"column_charge": "COLUMN CHARGE",
			&"cross_rain": "SPLINTER RAIN",
			&"horizontal_wave": "HARVEST WAVES",
			&"vertical_swords": "FALLING STAKES",
			&"bombs": "SEED CHAIN"}.get(state.warning.kind, "DODGE")
	else:
		%Threat.text = ""

func _update_card(title: Label, key: String, slot: int, deck: Dictionary) -> void:
	if slot >= deck.hand.size() or deck.hand[slot].is_empty():
		title.text = "%s  /  RELOADING" % key if deck.shuffle_remaining > 0 else "%s  /  EMPTY" % key
		title.modulate = Color("8993aa")
		title.tooltip_text = ""
		return
	var card: Dictionary = deck.hand[slot]
	title.text = "%s  /  %s   [%d]" % [key, card.name.to_upper(), card.cost]
	title.modulate = card.color if deck.mana >= card.cost else Color("ff8880")
	title.tooltip_text = card.description

func _unhandled_input(event: InputEvent) -> void:
	if not _running or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"combat_pause") and not event.is_echo():
		set_paused(not get_state().suspended)
		get_viewport().set_input_as_handled()

func _on_focus_lost() -> void:
	# Focus returning never resumes combat implicitly. The player chooses Resume.
	# A duplicate pause must not steal focus from the wrapper menu/credits.
	if _running and not get_state().suspended:
		set_paused(true)
