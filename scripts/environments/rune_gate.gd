class_name RuneGate
extends Node2D

signal gate_changed

@export var encounter_id: StringName
@export var return_encounter_id: StringName
@export var return_activation_region := Rect2(60, -250, 1190, 500)

var _forward_complete := false
var _return_complete := false
var _return_armed := false
var _locked := false
var _required_encounter: StringName = &""
var _near_player := false
var _fade: Tween

@onready var _body: StaticBody2D = $Barrier
@onready var _shape: CollisionShape2D = $Barrier/Shape
@onready var _energy: AnimatedSprite2D = $Energy
@onready var _label: Label = $SealName

func _ready() -> void:
	_refresh(false)

func set_progress(forward_complete: bool, return_complete: bool, animate := true) -> void:
	_forward_complete = forward_complete
	_return_complete = return_complete
	_refresh(animate)

func update_player(point: Vector2) -> void:
	_near_player = global_position.distance_to(point) < 280.0
	# The return seal never blocks entry to its own challenger. Close only once
	# Arthur is safely beyond the doorway, and latch that state for this run.
	if not return_encounter_id.is_empty() and _forward_complete and not _return_complete and not _return_armed:
		if return_activation_region.has_point(to_local(point)):
			_return_armed = true
			_refresh(true)
	_label.visible = _near_player and _locked

func is_locked() -> bool:
	return _locked

func required_encounter() -> StringName:
	return _required_encounter

func barrier_rect() -> Rect2:
	var rectangle := _shape.shape as RectangleShape2D
	return _shape.global_transform * Rect2(-rectangle.size * 0.5, rectangle.size)

func get_state() -> Dictionary:
	return {"locked": _locked, "required_encounter": _required_encounter,
		"return_armed": _return_armed}

func _refresh(animate: bool) -> void:
	var required: StringName = &""
	if not encounter_id.is_empty() and not _forward_complete:
		required = encounter_id
	elif _return_armed and not _return_complete:
		required = return_encounter_id
	var locked := not required.is_empty()
	var changed := locked != _locked or required != _required_encounter
	_required_encounter = required
	_locked = locked
	_body.collision_layer = 1 if locked else 0
	_label.text = str(required).to_upper() + " SEAL"
	_label.visible = _near_player and locked
	if not changed and animate:
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if locked:
		_energy.modulate.a = 1.0
		_energy.show()
		_energy.play(&"locked")
	elif animate and _energy.visible:
		_fade = create_tween()
		_fade.tween_property(_energy, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_fade.tween_callback(func():
			_energy.stop()
			_energy.hide())
	else:
		_energy.stop()
		_energy.hide()
	if changed:
		gate_changed.emit()

func _exit_tree() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
