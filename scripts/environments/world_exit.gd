class_name WorldExit
extends Resource

@export var label := "Enter"
@export var position := Vector2.ZERO
@export_range(30, 300) var radius := 140.0
@export var destination: StringName
@export var arrival := Vector2.ZERO
