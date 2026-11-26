class_name SpellDeck
extends Node

signal spell_cast(card: SpellCard, cast_count: int)
signal shuffle_started

var loadout: SpellLoadout
var _hand: Array[SpellCard] = []
var _draw: Array[SpellCard] = []
var _mana := 0.0
var _casts := 0
var _cast_counts: Dictionary[StringName, int] = {}
var _shuffle_remaining := 0.0
var _shuffle_duration := 0.0
var _shuffles := 0
var _rng := RandomNumberGenerator.new()

func reset(config: SpellLoadout) -> void:
	loadout = config
	_mana = config.max_mana
	_casts = 0
	_cast_counts.clear()
	_shuffle_remaining = 0.0
	_shuffle_duration = 0.0
	_shuffles = 0
	if config.shuffle_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = config.shuffle_seed
	_reload()

func advance(delta: float) -> void:
	_mana = minf(loadout.max_mana, _mana + loadout.mana_per_second * delta)
	if _shuffle_remaining > 0.0:
		_shuffle_remaining = maxf(0.0, _shuffle_remaining - delta)
		if _shuffle_remaining == 0.0:
			_reload()

func cast_slot(slot: int) -> bool:
	if slot < 0 or slot >= _hand.size() or _hand[slot] == null or _mana < _hand[slot].mana_cost:
		return false
	var card := _hand[slot]
	_mana -= card.mana_cost
	_hand[slot] = null
	if slot == 1:
		_hand[1] = _hand[0]
		_hand[0] = null
	_casts += 1
	_cast_counts[card.id] = _cast_counts.get(card.id, 0) + 1
	if not _draw.is_empty():
		_hand[0] = _draw.pop_back()
	spell_cast.emit(card, _casts)
	if _hand.all(func(loaded: SpellCard): return loaded == null) and _draw.is_empty():
		shuffle()
	return true

func shuffle() -> bool:
	if _shuffle_remaining > 0.0:
		return false
	_hand.clear()
	_draw.clear()
	_shuffle_remaining = minf(loadout.max_shuffle_seconds, loadout.shuffle_seconds + _shuffles * loadout.shuffle_growth)
	_shuffle_duration = _shuffle_remaining
	_shuffles += 1
	shuffle_started.emit()
	return true

func get_state() -> Dictionary:
	var hand: Array[Dictionary] = []
	var loaded := 0
	for card in _hand:
		hand.append(card.snapshot() if card != null else {})
		if card != null:
			loaded += 1
	return {"hand": hand, "mana": _mana, "max_mana": loadout.max_mana if loadout != null else 0.0,
		"remaining": loaded + _draw.size(), "total": loadout.cards.size() if loadout != null else 0, "casts": _casts,
		"cast_counts": _cast_counts.duplicate(),
		"shuffle_remaining": _shuffle_remaining, "shuffle_duration": _shuffle_duration, "shuffles": _shuffles}

func _reload() -> void:
	_hand.assign([null, null])
	_draw.assign(loadout.cards)
	for index in range(_draw.size() - 1, 0, -1):
		var other := _rng.randi_range(0, index)
		var card := _draw[index]
		_draw[index] = _draw[other]
		_draw[other] = card
	_draw_card()
	_draw_card()

func _draw_card() -> void:
	if not _draw.is_empty():
		_hand[1] = _hand[0]
		_hand[0] = _draw.pop_back()
