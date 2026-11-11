class_name FighterStats
extends Resource

@export var display_name := "Arthur"
@export_range(1, 10000) var max_hp := 200
@export_range(0.02, 2.0) var move_interval := 0.1
@export_range(0.02, 5.0) var fire_interval := 0.15
@export_range(1, 1000) var shot_damage := 2
@export_range(0.1, 100.0) var projectile_speed := 16.0
@export_range(0.0, 2.0) var hit_protection := 0.35
