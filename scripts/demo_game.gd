extends Node2D

@export var opening_lines: Array[DialogueLine] = []
@export var encounter_lines: Array[DialogueLine] = []
@export var victory_line: DialogueLine
@export var return_line: DialogueLine
@export var movement_bounds := Rect2(70, 635, 1140, 55)
@export var scar_interaction_radius := 150.0
@export var connected_world := false
@export var opening_zone: StringName = &"village"
@export var opening_spawn_path: NodePath = ^"Spawns/VillageStart"
@export var opening_actor_path: NodePath = ^"Exploration/Village/Ker"
@export_range(0.75, 2.0) var exploration_camera_zoom := 1.25

var _mode: StringName = &"dialogue"
var _zone: StringName = &"village"
var _after_dialogue: StringName = &"exploration"
var _music_muted := false
var _music_track := ""
var _ambience_track := ""
var _menu_suspended := false
var _resume_blocked_actions: Array[StringName] = []
var _resume_input_frame := -1

@onready var _arthur = $Exploration/Arthur
@onready var _scar = get_node_or_null("Exploration/Scar")
@onready var _dialogue = $UI/DialogueDock/DialogueBox
@onready var _battle = $UI/Battle
@onready var _prompt: Label = %InteractionPrompt
@onready var _music: AudioStreamPlayer = $Music
@onready var _ambience: AudioStreamPlayer = $Ambience
@onready var _camera: Camera2D = $Exploration/Arthur/Camera
@onready var _world: ContinuousWorld = $Exploration as ContinuousWorld
var _rooms: Dictionary = {}
var _room: ExplorationRoom
var _opponent: StringName = &"scar"
var _puddle_death: Control
var _puddle_respawn := Vector2.ZERO
var _dialogue_focus: Node2D

func _ready() -> void:
	get_window().theme = preload("res://assets/ui/demo_theme.tres")
	for child in $Exploration.get_children():
		if child is ExplorationRoom:
			_rooms[StringName(child.name.to_lower())] = child
			var actor := child.get_encounter_actor() as Node2D
			if actor != null and actor.has_method("face_left"):
				actor.face_left(true)
	_dialogue.finished.connect(_on_dialogue_finished)
	_dialogue.line_presented.connect(_on_dialogue_line_presented)
	_battle.return_requested.connect(_on_battle_return)
	if connected_world:
		_puddle_death = preload("res://scenes/ui/puddle_death.tscn").instantiate()
		$UI.add_child(_puddle_death)
		_puddle_death.get_node("Center/Panel/Margin/Rows/Retry").pressed.connect(retry_puddle)
		_arthur.puddle_entered.connect(_on_puddle_entered)
	_set_zone(opening_zone, get_node(opening_spawn_path).global_position)
	var ker: Node2D = get_node(opening_actor_path)
	ker.face_left(ker.global_position.x > _arthur.global_position.x)
	_arthur.animated_sprite.flip_h = ker.global_position.x < _arthur.global_position.x
	_arthur.set_physics_process(false)
	_dialogue.open(opening_lines)
	_update_prompt()

func get_demo_state() -> Dictionary:
	return {"mode": _mode, "zone": _zone, "arthur_position": _arthur.position, "dialogue_active": _dialogue.is_active(), "dialogue_text": _dialogue.get_current_text(), "battle": _battle.get_state(), "menu_suspended": _menu_suspended, "music": {"track": _music_track, "playing": _music.playing, "muted": _music_muted, "paused": _music.stream_paused}}

func set_menu_suspended(value: bool) -> void:
	if value == _menu_suspended:
		return
	_menu_suspended = value
	if _mode == &"battle":
		_battle.set_paused(value)
	if not value and _mode == &"exploration":
		_resume_blocked_actions.clear()
		_resume_input_frame = Engine.get_physics_frames()
		for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"run", &"jump"]:
			# Jump uses a physics just-pressed edge, which can outlive the GUI
			# frame that activated Resume. Check its release in physics time.
			if action == &"jump" or Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
				_resume_blocked_actions.append(action)
		_arthur.set_physics_process(_resume_blocked_actions.is_empty())
	process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	_music.stream_paused = value
	_ambience.stream_paused = value
	for player in find_children("*", "AudioStreamPlayer", true, false):
		player.stream_paused = value
	$Exploration.visible = not value
	$UI.visible = not value

func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_music.volume_db = -80.0 if muted else -12.0
	_ambience.volume_db = -80.0 if muted else -22.0

func _play_music(path: String) -> void:
	if _music_track == path:
		return
	_music_track = path
	var stream := load(path).duplicate() as AudioStream
	stream.loop = true
	_music.stream = stream
	set_music_muted(_music_muted)
	_music.play()

func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	_ambience.stop()
	_ambience.stream = null

func advance_dialogue() -> bool:
	return _dialogue.advance() if not _menu_suspended else false

func interact() -> bool:
	if _mode != &"exploration" or _menu_suspended:
		return false
	var exit := _room.exit_near(_arthur.global_position)
	if exit != null:
		_set_zone(exit.destination, exit.arrival)
		return true
	if not connected_world and _zone == &"forest" and _arthur.position.distance_to(_scar.position) < scar_interaction_radius:
		_opponent = &"scar"
		_open_dialogue(encounter_lines, &"battle")
		return true
	if _room.encounter_near(_arthur.global_position):
		_opponent = _room.encounter_id
		if _opponent == &"scar":
			_open_dialogue(encounter_lines, &"battle")
			return true
		var line := DialogueLine.new()
		line.speaker = str(_opponent).capitalize()
		line.text = "A challenger in %s. Ready your spells." % _room.display_name
		_open_dialogue([line], &"battle")
		return true
	return false

func retry_battle() -> bool:
	return _battle.retry_encounter() if _mode == &"battle" and not _menu_suspended else false

func _on_puddle_entered(safe_position: Vector2) -> void:
	if _mode != &"exploration":
		return
	_puddle_respawn = _world.constrain_position(safe_position, safe_position)
	_mode = &"puddle_death"
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(false)
	$Exploration.process_mode = Node.PROCESS_MODE_DISABLED
	_puddle_death.show()
	_puddle_death.get_node("Center/Panel/Margin/Rows/Retry").grab_focus()
	_update_prompt()

func retry_puddle() -> bool:
	if _mode != &"puddle_death" or _menu_suspended:
		return false
	_puddle_death.hide()
	_arthur.global_position = _puddle_respawn
	_arthur.jump_height = 0.0
	_arthur.jump_velocity = 0.0
	_arthur.is_airborne = false
	_arthur.velocity = Vector2.ZERO
	_arthur.update_state(false)
	_arthur.update_visuals()
	$Exploration.process_mode = Node.PROCESS_MODE_INHERIT
	_mode = &"exploration"
	# Reuse the menu's release gate so held movement cannot cause an instant death.
	_menu_suspended = true
	set_menu_suspended(false)
	return true

func return_from_battle() -> bool:
	return _battle.request_return() if _mode == &"battle" and not _menu_suspended else false

func _open_dialogue(lines: Array[DialogueLine], next_mode: StringName) -> void:
	_mode = &"dialogue"
	_after_dialogue = next_mode
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(false)
	_dialogue.open(lines)
	_update_prompt()

func _set_zone(zone: StringName, position_in_zone: Vector2) -> void:
	if not _rooms.has(zone):
		return
	_zone = zone
	_room = _rooms[zone]
	if connected_world:
		_arthur.movement_world = _world
		_arthur.global_position = _world.constrain_position(position_in_zone, position_in_zone)
		_arthur.velocity = Vector2.ZERO
		movement_bounds = _world.bounds
		_arthur.movement_bounds = movement_bounds
		_update_connected_camera()
		_camera.reset_smoothing()
		_apply_room_audio()
		_update_prompt()
		return
	for room_node: ExplorationRoom in _rooms.values():
		room_node.visible = room_node == _room
		room_node.process_mode = Node.PROCESS_MODE_INHERIT if room_node == _room else Node.PROCESS_MODE_DISABLED
		room_node.get_node("Ground").collision_enabled = room_node == _room
		for body in room_node.find_children("*", "StaticBody2D", true, false):
			body.collision_layer = 1 if room_node == _room else 0
	_scar.visible = zone == &"forest"
	_scar.face_left(true)
	_arthur.position = position_in_zone
	_arthur.velocity = Vector2.ZERO
	movement_bounds = _room.movement_bounds
	_arthur.movement_bounds = movement_bounds
	_arthur.clamp_to_movement_bounds()
	_camera.limit_left = int(_room.camera_bounds.position.x)
	_camera.limit_top = int(_room.camera_bounds.position.y)
	_camera.limit_right = int(_room.camera_bounds.end.x)
	_camera.limit_bottom = int(_room.camera_bounds.end.y + 144)
	var compact := zone in [&"cavern", &"depths"]
	_camera.zoom = Vector2.ONE * (0.85 if compact else 1.0)
	_camera.position_smoothing_enabled = not compact
	_camera.limit_left = -114 if compact else 0
	_camera.limit_right = 1394 if compact else 1800
	if compact:
		_camera.global_position = Vector2(640, 508.25)
	else:
		_camera.position = Vector2(0, 72.0 / _arthur.scale.y)
	_camera.reset_smoothing()
	_apply_room_audio()
	_update_prompt()

func _apply_room_audio() -> void:
	_play_music(_room.music.resource_path)
	var ambience_path := _room.ambience.resource_path if _room.ambience != null else ""
	if _ambience_track == ambience_path:
		return
	_ambience_track = ambience_path
	_ambience.stop()
	_ambience.stream = null
	if _room.ambience != null:
		_ambience.stream = _room.ambience.duplicate()
		_ambience.stream.loop = true
		_ambience.play()

func _on_dialogue_finished() -> void:
	_mode = _after_dialogue
	_dialogue_focus = null
	_play_music(_room.music.resource_path)
	_arthur.velocity = Vector2.ZERO
	_arthur.set_physics_process(_mode == &"exploration")
	if _mode == &"battle":
		$Exploration.process_mode = Node.PROCESS_MODE_DISABLED
		_battle.set_biome(load("res://resources/cavepave/biomes/" + str(_room.biome) + ".tres"))
		_play_music(_battle.biome.music.resource_path)
		_ambience.stream_paused = true
		_battle.show()
		_battle.start_battle(_opponent)
	else:
		_ambience.stream_paused = false
	_update_prompt()

func _on_battle_return(outcome: StringName) -> void:
	$Exploration.process_mode = Node.PROCESS_MODE_INHERIT
	_battle.hide()
	_play_music(_room.music.resource_path)
	_ambience.stream_paused = false
	if _opponent == &"scar":
		_open_dialogue([victory_line if outcome == &"victory" else return_line], &"exploration")
	else:
		var line := DialogueLine.new()
		line.text = "Back in %s. The challenger can be faced again." % _room.display_name
		_open_dialogue([line], &"exploration")

func _physics_process(delta: float) -> void:
	if not _resume_blocked_actions.is_empty():
		# Input delivered during a physics-frame signal can tag its edge for
		# the following tick. Do not unblock within that same input frame.
		if Engine.get_physics_frames() <= _resume_input_frame:
			return
		for action in _resume_blocked_actions.duplicate():
			if not Input.is_action_pressed(action) and not Input.is_action_just_pressed(action):
				_resume_blocked_actions.erase(action)
		if _resume_blocked_actions.is_empty() and _mode == &"exploration":
			_arthur.set_physics_process(true)
	if connected_world and _mode == &"exploration":
		var next_room := _world.room_at(_arthur.global_position)
		if next_room != null and next_room != _room:
			_room = next_room
			_zone = StringName(_room.name.to_lower())
			_apply_room_audio()
	if connected_world:
		_update_connected_camera(delta)

func _on_dialogue_line_presented(line: DialogueLine) -> void:
	_dialogue_focus = null
	if line.speaker == "Arthur":
		_dialogue_focus = _arthur
	elif line.speaker == "Ker":
		_dialogue_focus = get_node(opening_actor_path)
	elif line.speaker == "Scar" and not connected_world and _zone == &"forest":
		_dialogue_focus = _scar
	elif _room != null and line.speaker.to_lower() == str(_room.encounter_id):
		_dialogue_focus = _room.get_encounter_actor()
		if _dialogue_focus == null and _room.encounter_actor_path.is_empty():
			_dialogue_focus = _room.get_node_or_null("Challenger")
	if is_instance_valid(_dialogue_focus) and _dialogue_focus.global_position.distance_to(_arthur.global_position) > 600:
		_dialogue_focus = null

func _update_connected_camera(delta := 0.0) -> void:
	if _mode in [&"battle", &"puddle_death"]:
		return
	# All seven areas share one frame. Per-area limits can clamp the rendered
	# centre instantly, bypassing smoothing before Arthur even crosses a join.
	var region := _world.camera_bounds
	var zoom := exploration_camera_zoom
	_camera.zoom = Vector2.ONE * zoom
	_camera.limit_left = ceili(region.position.x)
	_camera.limit_top = ceili(region.position.y)
	_camera.limit_right = floori(region.end.x)
	_camera.limit_bottom = floori(region.end.y)
	var target := Vector2.ZERO
	if _mode == &"dialogue" and is_instance_valid(_dialogue_focus):
		target = (_dialogue_focus.global_position - _arthur.global_position) * 0.55
		target.y += _dialogue.box_height * 0.5 / zoom
	_camera.position = _camera.position.lerp(target, 1.0 - exp(-delta * 5.0)) if delta > 0 else target

func _process(delta: float) -> void:
	if _room != null:
		if connected_world:
			_world.update_occlusion(_arthur.global_position, delta)
		elif _zone in [&"cavern", &"depths"]:
			_camera.global_position = Vector2(640, 508.25)
		if not connected_world:
			_room.update_occlusion(_arthur.global_position, delta)
	_update_prompt()

func _update_prompt() -> void:
	if _mode != &"exploration":
		_prompt.text = ""
	else:
		var exit := _room.exit_near(_arthur.global_position)
		if exit != null:
			_prompt.text = "Press E · " + exit.label
		elif not connected_world and _zone == &"forest" and _arthur.position.distance_to(_scar.position) < scar_interaction_radius:
			_prompt.text = "Press E to talk to Scar."
		elif _room.encounter_near(_arthur.global_position):
			_prompt.text = "Press E · Challenge " + str(_room.encounter_id).capitalize()
		else:
			_prompt.text = ""
	_prompt.visible = not _prompt.text.is_empty()
	var screen_point: Vector2 = _arthur.get_global_transform_with_canvas().origin
	_prompt.position = Vector2(clampf(screen_point.x - _prompt.size.x * 0.5, 16.0, 1280.0 - _prompt.size.x - 16.0), clampf(screen_point.y - _arthur.jump_height - 132.0, 16, 670))

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_M:
		set_music_muted(not _music_muted)
		get_viewport().set_input_as_handled()
	elif _mode == &"dialogue" and key == KEY_E:
		advance_dialogue()
		get_viewport().set_input_as_handled()
	elif _mode == &"exploration" and key == KEY_E:
		interact()
		get_viewport().set_input_as_handled()
