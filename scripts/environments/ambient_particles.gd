@tool
extends Node2D

@export var textures: Array[Texture2D] = []
@export_range(0, 120) var amount := 28
@export var region := Rect2(0, 0, 1800, 1000)
@export var velocity := Vector2(24, 48)
@export var particle_scale := 1.4
@export var tint := Color.WHITE
@export var random_seed := 26
@export var shadow_textures: Array[Texture2D] = []

var _particles: Array[Dictionary] = []
var _time := 0.0

func _ready() -> void:
	if material is ShaderMaterial:
		material = material.duplicate()
		material.set_shader_parameter("animation_time", _time)
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	for index in range(amount):
		_particles.append({"point": Vector2(rng.randf_range(0, region.size.x), rng.randf_range(0, region.size.y)),
			"phase": rng.randf_range(0, TAU), "speed": rng.randf_range(0.6, 1.3),
			"depth": rng.randf_range(0.65, 1.2), "texture": index % maxi(1, textures.size())})
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if material is ShaderMaterial:
		material.set_shader_parameter("animation_time", _time)
	var gust := 0.7 + 0.3 * sin(_time * 0.43)
	for particle in _particles:
		particle.point += Vector2(velocity.x * gust, velocity.y) * particle.speed * delta
		particle.point.x = wrapf(particle.point.x, 0, region.size.x)
		particle.point.y = wrapf(particle.point.y, 0, region.size.y)
	queue_redraw()

func _draw() -> void:
	for particle in _particles:
		var point: Vector2 = region.position + particle.point + Vector2(sin(_time * 1.3 + particle.phase) * 18, 0)
		if textures.is_empty():
			draw_circle(point, particle_scale, tint)
			continue
		var texture: Texture2D = textures[particle.texture]
		var tumble: float = _time * particle.speed * 2.1 + particle.phase
		var turn: float = sin(tumble * 0.65) * 0.65 + particle.phase
		var leaf_scale: Vector2 = Vector2(0.22 + absf(cos(tumble)) * 0.78, 1.0) * particle_scale * particle.depth
		if not shadow_textures.is_empty():
			var shadow: Texture2D = shadow_textures[particle.texture % shadow_textures.size()]
			draw_set_transform(point + Vector2(8, 14) * particle.depth, turn, leaf_scale)
			draw_texture(shadow, -shadow.get_size() * 0.5, Color(0.3, 0.22, 0.16, 0.18 * tint.a))
		draw_set_transform(point, turn, leaf_scale)
		var facing_light := 0.88 + 0.12 * cos(tumble)
		draw_texture(texture, -texture.get_size() * 0.5, Color(tint.r * facing_light, tint.g * facing_light, tint.b * facing_light, tint.a))
	draw_set_transform(Vector2.ZERO)
