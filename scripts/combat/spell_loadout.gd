class_name SpellLoadout
extends Resource

@export var cards: Array[SpellCard] = []
@export_range(1.0, 20.0) var max_mana := 8.0
@export_range(0.0, 10.0) var mana_per_second := 1.0
# Zero uses a fresh random order. Nonzero seeds support reproducible authored kits.
@export var shuffle_seed := 0
@export_range(0.05, 10.0) var shuffle_seconds := 2.5
@export_range(0.0, 1.0) var shuffle_growth := 0.15
@export_range(0.05, 10.0) var max_shuffle_seconds := 3.0
@export_range(0.0, 1.0) var shuffle_shield_loss := 0.4
# Artifact effect in the reference build, not an intrinsic shuffle rule.
@export_range(0.0, 5.0) var shuffle_freeze_seconds := 0.0

func configuration_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	if cards.is_empty() or max_mana <= 0 or mana_per_second < 0:
		errors.append("Assign spells, positive maximum mana and nonnegative regeneration.")
	for card in cards:
		if card == null or card.id.is_empty() or not SpellCard.Effect.values().has(card.effect) or card.mana_cost < 0 or card.mana_cost > max_mana or card.amount < 0 or card.projectile_speed <= 0 or card.shot_interval <= 0 or card.forward_tiles < 1:
			errors.append("Spells need an ID, affordable mana cost, nonnegative amount and positive projectile timings.")
		elif card.area_radius < 0 or card.area_radius > 3 or card.windup_seconds < 0 or card.duration_seconds <= 0 or card.root_seconds < 0:
			errors.append("Spatial spells need a bounded area, nonnegative windup/root and positive duration.")
	if shuffle_seconds <= 0 or max_shuffle_seconds < shuffle_seconds or shuffle_growth < 0 or shuffle_shield_loss < 0 or shuffle_shield_loss > 1 or shuffle_freeze_seconds < 0:
		errors.append("Use positive bounded shuffle timing, growth and shield loss from zero to one.")
	return errors
