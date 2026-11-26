@tool
extends Sprite2D

var _wind_time := 0.0

func _ready() -> void:
	if material is ShaderMaterial:
		# Each tree owns its clock; never mutate another room's material instance.
		material = material.duplicate()
		material.set_shader_parameter("animation_time", _wind_time)
		material.set_shader_parameter("phase", global_position.x * 0.017 + global_position.y * 0.009)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not material is ShaderMaterial:
		return
	_wind_time += delta
	material.set_shader_parameter("animation_time", _wind_time)
