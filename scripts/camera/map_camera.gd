extends Camera2D
## Map exploration camera; independent of the project's input settings.

@export var world_size := Vector2(2000, 1100)
@export var pan_speed := 650.0
@export var maximum_zoom := 3.0
@export var keyboard_pan_enabled := false

var minimum_zoom := 0.6

func _ready() -> void:
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	fit_map()

func _process(delta: float) -> void:
	var direction := Vector2.ZERO
	if keyboard_pan_enabled and (Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)):
		direction.x -= 1
	if keyboard_pan_enabled and (Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)):
		direction.x += 1
	if keyboard_pan_enabled and (Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)):
		direction.y -= 1
	if keyboard_pan_enabled and (Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)):
		direction.y += 1
	position += direction.normalized() * pan_speed * delta / zoom.x
	clamp_to_map()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			position -= event.relative / zoom
			clamp_to_map()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_map_zoom(zoom.x * 1.2)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_map_zoom(zoom.x / 1.2)
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			fit_map()
			get_viewport().set_input_as_handled()

func fit_map() -> void:
	update_minimum_zoom()
	zoom = Vector2.ONE * minimum_zoom
	position = world_size / 2
	clamp_to_map()

func set_map_zoom(value: float) -> void:
	zoom = Vector2.ONE * clampf(value, minimum_zoom, maxf(maximum_zoom, minimum_zoom))
	clamp_to_map()

func update_minimum_zoom() -> void:
	var viewport_size := get_viewport_rect().size
	minimum_zoom = maxf(viewport_size.x / world_size.x, viewport_size.y / world_size.y)

func clamp_to_map() -> void:
	var half_view := get_viewport_rect().size / (zoom * 2)
	position.x = clampf(position.x, half_view.x, maxf(half_view.x, world_size.x - half_view.x))
	position.y = clampf(position.y, half_view.y, maxf(half_view.y, world_size.y - half_view.y))

func _on_viewport_size_changed() -> void:
	update_minimum_zoom()
	set_map_zoom(zoom.x)
