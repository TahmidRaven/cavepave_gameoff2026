extends Node2D

@export var amplitude := Vector2(24, 12)
@export var period := 4.0
var _origin := Vector2.ZERO
var _time := 0.0

func _ready() -> void:
	_origin = position

func _process(delta: float) -> void:
	_time += delta
	position = _origin + Vector2(sin(_time * TAU / period), cos(_time * TAU / period * 1.4)) * amplitude
