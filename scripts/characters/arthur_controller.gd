extends CharacterBody2D

signal state_changed(previous_state: int, current_state: int)
signal footstep

enum State { IDLE, WALK, RUN, JUMP }

@export_category("Movement")
@export var walk_speed := 180.0
@export var run_speed := 300.0
@export var acceleration := 1500.0
@export var braking := 2000.0
@export var movement_bounds := Rect2()

@export_category("Top-down jump")
@export var jump_impulse := 340.0
@export var jump_gravity := 1000.0

var state: State = State.IDLE
var is_airborne := false
var jump_height := 0.0
var jump_velocity := 0.0
var _step_distance := 0.0
var _footsteps: AudioStreamPlayer
var movement_world: ContinuousWorld
const FOOTSTEPS := {
	&"default": preload("res://assets/cavepave/audio_update/sfx/sfx_footstep.wav"),
	&"forest": preload("res://assets/cavepave/audio_update/sfx/sfx_grassfootstep.wav"),
	&"shore": preload("res://assets/cavepave/audio_update/sfx/sfx_sandfootstep.wav"),
	&"cave": preload("res://assets/cavepave/audio_update/sfx/sfx_cavefootstep.wav"),
}

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ground_shadow: Polygon2D = $GroundShadow
@onready var sprite_rest_position: Vector2 = animated_sprite.position

func _ready() -> void:
	_footsteps = AudioStreamPlayer.new()
	_footsteps.name = "Footsteps"
	_footsteps.stream = FOOTSTEPS[&"default"]
	_footsteps.volume_db = -3.0
	add_child(_footsteps)
	update_visuals()

func set_footstep_biome(biome: StringName) -> void:
	_footsteps.stream = FOOTSTEPS.get(biome, FOOTSTEPS[&"default"])

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running := Input.is_action_pressed("run")
	update_velocity(direction, running, delta)
	if Input.is_action_just_pressed("jump"):
		start_jump()
	update_jump(delta)
	var before := global_position
	move_and_slide()
	clamp_to_movement_bounds()
	if movement_world != null:
		global_position = movement_world.constrain_position(global_position, before)
	if not is_airborne:
		_step_distance += global_position.distance_to(before)
		if _step_distance >= 48:
			_step_distance = 0
			if movement_world != null:
				var room := movement_world.room_at(global_position)
				if room != null:
					set_footstep_biome(room.biome)
			_footsteps.pitch_scale = 1.08 if running else 1.0
			_footsteps.play()
			footstep.emit()
	update_state(running)
	update_visuals()

func update_velocity(direction: Vector2, running: bool, delta: float) -> void:
	var speed := run_speed if running else walk_speed
	var rate := braking if direction.is_zero_approx() else acceleration
	velocity = velocity.move_toward(direction * speed, rate * delta)

func _exit_tree() -> void:
	if is_instance_valid(_footsteps):
		_footsteps.stop()
		_footsteps.stream = null

func start_jump() -> void:
	if is_airborne:
		return
	is_airborne = true
	jump_velocity = jump_impulse

func update_jump(delta: float) -> void:
	if not is_airborne:
		return
	# Keep the body at ground level; only the sprite rises in this top-down map.
	jump_height += jump_velocity * delta - 0.5 * jump_gravity * delta * delta
	jump_velocity -= jump_gravity * delta
	if jump_height > 0.0:
		return
	jump_height = 0.0
	jump_velocity = 0.0
	is_airborne = false

func clamp_to_movement_bounds() -> void:
	if not movement_bounds.has_area():
		return
	var bounded_position := global_position.clamp(movement_bounds.position, movement_bounds.end)
	if not is_equal_approx(bounded_position.x, global_position.x):
		velocity.x = 0.0
	if not is_equal_approx(bounded_position.y, global_position.y):
		velocity.y = 0.0
	global_position = bounded_position

func update_state(running: bool) -> void:
	var next_state := State.IDLE
	if is_airborne:
		next_state = State.JUMP
	elif velocity.length_squared() > 0.01:
		next_state = State.RUN if running else State.WALK
	if state == next_state:
		return
	var previous_state := state
	state = next_state
	state_changed.emit(previous_state, state)

func update_visuals() -> void:
	var animation: StringName = &"idle"
	match state:
		State.WALK:
			animation = &"walk"
		State.RUN:
			animation = &"run"
		State.JUMP:
			animation = &"jump"
	if animated_sprite.animation != animation or not animated_sprite.is_playing():
		animated_sprite.play(animation)
	if absf(velocity.x) > 0.1:
		animated_sprite.flip_h = velocity.x < 0.0
	animated_sprite.position = sprite_rest_position + Vector2(0, -jump_height)
	ground_shadow.visible = is_airborne
	var maximum_height := jump_impulse * jump_impulse / (2.0 * maxf(jump_gravity, 0.01))
	var height_ratio := clampf(jump_height / maxf(maximum_height, 0.01), 0.0, 1.0)
	ground_shadow.scale = Vector2.ONE * lerpf(1.0, 0.65, height_ratio)
