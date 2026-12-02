extends Control

signal return_requested(outcome: StringName)
signal encounter_finished(opponent: StringName, outcome: StringName)

@export var scar_music: AudioStream = preload("res://assets/cavepave/audio_update/music/scar.ogg")

var _running := false
var _encounter_valid := false
var biome: BattleBiome
var _biome_view: Node2D
var _opponent: StringName = &"scar"
var _entry_cards: Array[AnimatedSprite2D] = []
var _base_enemy_stats: FighterStats

func encounter_music(opponent: StringName) -> AudioStream:
	return scar_music if opponent == &"scar" else biome.music

func set_opponent(id: StringName) -> void:
	assert(id in [&"scar", &"haze", &"thrantis"])
	var previous := _opponent
	_opponent = id
	var enemy = _arena.get_node("Fighters/Scar")
	var view = enemy.get_node("View")
	var sprite: AnimatedSprite2D = view.get_node("Sprite")
	view.clip_anchors = {}
	if id == &"scar":
		sprite.sprite_frames = preload("res://assets/character_animations/scar/scar_sprite_frames.tres")
		view.ground_anchor = Vector2(80, 118)
		view.ranged_anchor = Vector2(80, 118)
		view.firing_clip = &"shoot"
		view.native_facing_left = true
	else:
		sprite.sprite_frames = load("res://resources/cavepave/frames/" + str(id) + ".tres")
		view.ground_anchor = Vector2(115, 158) if id == &"thrantis" else Vector2(50, 96)
		view.ranged_anchor = view.ground_anchor
		view.firing_clip = &"attack"
		view.native_facing_left = true
		if id == &"haze":
			view.clip_anchors = {&"attack": Vector2(75, 121)}
	if id != &"scar":
		enemy.stats = _base_enemy_stats.duplicate()
		enemy.stats.display_name = str(id).capitalize()
	elif previous != &"scar":
		enemy.stats = _base_enemy_stats
	for card in _entry_cards:
		card.hide()
		card.queue_free()
	_entry_cards.clear()
	for card_id in ([&"arthur"] if id == &"scar" else [&"arthur", id]):
		var card := AnimatedSprite2D.new()
		card.sprite_frames = load("res://resources/cavepave/frames/" + str(card_id) + "_card.tres")
		card.scale = Vector2(0.45, 0.45)
		card.position = Vector2(260 if card_id == &"arthur" else 1020, 152)
		card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(card)
		card.play(&"idle")
		_entry_cards.append(card)

func set_biome(value: BattleBiome) -> void:
	biome = value
	if _biome_view != null:
		remove_child(_biome_view)
		_biome_view.queue_free()
	$ForestBackdrop.hide()
	_biome_view = biome.backdrop.instantiate()
	add_child(_biome_view)
	move_child(_biome_view, 0)
	_biome_view.scale = Vector2(1.28, 1.08) if biome.id == &"cave" else Vector2(0.86, 0.86)
	_biome_view.position = Vector2(-180, -25) if biome.id == &"cave" else Vector2(-80, 0)
	_biome_view.process_mode = Node.PROCESS_MODE_DISABLED
	for collision in _biome_view.find_children("*", "CollisionShape2D", true, false):
		collision.disabled = true
	_biome_view.get_node("Ground").collision_enabled = false
	for child in _biome_view.get_children():
		if child.name.ends_with("Gate") or child.name in ["Haze", "Thrantis", "VillagerOne", "VillagerTwo"]:
			child.hide()
	var board = _arena.get_node("Board")
	board.intact_texture = biome.intact_tile
	board.cracked_texture = biome.cracked_tile
	board.texture_tint = biome.tint
	board.queue_redraw()

@onready var _arena = $Arena
@onready var _menu: CenterContainer = $Menu
@onready var _resume: Button = %Resume

func _ready() -> void:
	_base_enemy_stats = _arena.get_node("Fighters/Scar").stats
	$FocusGuard.focus_lost.connect(_on_focus_lost)
	_arena.finished.connect(_on_finished)
	%Resume.pressed.connect(func(): set_paused(false))
	%Retry.pressed.connect(retry_encounter)
	%Leave.pressed.connect(request_return)
	_menu.hide()
	set_biome(preload("res://resources/cavepave/biomes/forest.tres"))
	var arthur_view = _arena.get_node("Fighters/Arthur/View")
	arthur_view.get_node("Sprite").sprite_frames = preload("res://resources/cavepave/frames/arthur.tres")
	arthur_view.ground_anchor = Vector2(64.5, 94)
	arthur_view.ranged_anchor = Vector2(76.5, 94)
	if get_tree().current_scene == self:
		start_battle()

func start_battle(opponent: StringName = &"") -> bool:
	set_opponent(_opponent if opponent.is_empty() else opponent)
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
	_biome_view.process_mode = Node.PROCESS_MODE_INHERIT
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
	_biome_view.process_mode = Node.PROCESS_MODE_DISABLED
	_menu.hide()
	return_requested.emit(outcome)
	return true

func set_paused(value: bool) -> void:
	if not _running or not _encounter_valid or not get_state().outcome.is_empty():
		return
	_arena.set_suspended(value)
	_biome_view.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	for card in _entry_cards:
		card.speed_scale = 0 if value else 1
	_menu.visible = value
	%MenuTitle.text = "PAUSED"
	%MenuDescription.text = "Combat is frozen. Release held controls before resuming."
	_resume.show()
	if value:
		_resume.grab_focus()
	else:
		get_viewport().gui_release_focus()

func _on_finished(outcome: StringName) -> void:
	_biome_view.process_mode = Node.PROCESS_MODE_DISABLED
	%MenuTitle.text = (str(_opponent).to_upper() + " DEFEATED") if outcome == &"victory" else "ARTHUR DOWN"
	%MenuDescription.text = "The field is quiet. Retry or return to exploration."
	_resume.hide()
	_menu.show()
	%Retry.grab_focus()
	_update_hud()
	encounter_finished.emit(_opponent, outcome)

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
	%ManaBar.max_value = deck.max_mana
	%ManaBar.value = deck.mana
	%ReloadBar.visible = deck.shuffle_remaining > 0
	%ReloadBar.value = 1.0 - deck.shuffle_remaining / deck.shuffle_duration if deck.shuffle_duration > 0 else 0.0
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
	_update_card(%LeftSpell, "J", 0, deck)
	_update_card(%RightSpell, "K", 1, deck)
	if state.chrono_remaining > 0:
		%Threat.text = "TIME STOP %.1fs" % state.chrono_remaining
	elif not state.warning.cells.is_empty():
		%Threat.text = {&"column_charge": "COLUMN CHARGE",
			&"lane_barrage": "BRIAR VOLLEY",
			&"scythe_sweep": "REAPING ARC",
			&"tile_eruption": "ROOT ERUPTION",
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
