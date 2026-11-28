class_name CombatFields
extends Node

signal impact(cells: Array[Vector2i], damage: int, team: int, root_seconds: float)
signal visual_impact(kind: StringName, cells: Array[Vector2i], team: int, facing: int)

@export_range(1, 128) var max_impact_visuals := 32
@export_range(0.05, 1.0) var impact_seconds := 0.32

var _entries: Array[Dictionary] = []

# Cells, damage and origin are captured on cast. Presentation never owns hit timing.
func place(kind: StringName, cells: Array[Vector2i], team: int, damage: int,
		delay: float, lifetime: float, color: Color, origin: Vector2i,
		facing: int, root_seconds := 0.0) -> void:
	if cells.is_empty():
		return
	if kind == &"trap":
		for old in _entries.duplicate():
			if old.kind == kind and old.team == team and old.cells == cells:
				_entries.erase(old)
	var entry := {"kind": kind, "cells": cells.duplicate(), "team": team,
		"damage": damage, "color": color, "origin": origin, "facing": facing,
		"root_seconds": root_seconds, "phase": &"windup", "remaining": delay,
		"duration": maxf(delay, 0.001), "lifetime": lifetime}
	_entries.append(entry)
	if delay <= 0:
		_activate(entry)

func advance(delta: float, occupants: Array[Dictionary]) -> void:
	if delta <= 0:
		return
	for entry in _entries.duplicate():
		entry.remaining -= delta
		if entry.phase == &"windup" and entry.remaining <= 0:
			_activate(entry)
		elif entry.remaining <= 0:
			_entries.erase(entry)
			continue
		if entry.phase == &"armed":
			for occupant in occupants:
				if occupant.team != entry.team and entry.cells.has(occupant.cell):
					_detonate(entry)
					break

func _activate(entry: Dictionary) -> void:
	if entry.kind == &"trap":
		entry.phase = &"armed"
		entry.remaining = entry.lifetime
		entry.duration = entry.lifetime
	else:
		_detonate(entry)

func _detonate(entry: Dictionary) -> void:
	# Bound spent visuals only. Never cancel an armed trap or pending damage to
	# make room for a cosmetic flash.
	var spent: Array[Dictionary] = []
	for old in _entries:
		if old.phase == &"impact":
			spent.append(old)
	while spent.size() >= maxi(1, max_impact_visuals):
		_entries.erase(spent.pop_front())
	entry.phase = &"impact"
	entry.remaining = impact_seconds
	entry.duration = impact_seconds
	if entry.kind not in [&"heal", &"guard"]:
		impact.emit(entry.cells, entry.damage, entry.team, entry.root_seconds)
	visual_impact.emit(entry.kind, entry.cells, entry.team, entry.facing)

func snapshot() -> Array[Dictionary]:
	return _entries.duplicate(true)

func clear() -> void:
	_entries.clear()
