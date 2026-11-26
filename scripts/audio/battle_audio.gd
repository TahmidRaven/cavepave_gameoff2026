extends Node

@export var arena_path: NodePath = ^".."

func _ready() -> void:
	var arena = get_node(arena_path)
	arena.weapon_fired.connect(func(): $Weapon.play())
	arena.spell_fired.connect(_on_spell)
	arena.fighter_hit.connect(func(team: int):
		if team == 0:
			$Damage.play())

func _on_spell(effect: int) -> void:
	if effect in [SpellCard.Effect.BOLT, SpellCard.Effect.BURST]:
		$Weapon.play()
	else:
		$Cast.play()

func _exit_tree() -> void:
	for player in get_children():
		player.stop()
		player.stream = null

func reset() -> void:
	for player in get_children():
		player.stop()
		player.stream_paused = false
