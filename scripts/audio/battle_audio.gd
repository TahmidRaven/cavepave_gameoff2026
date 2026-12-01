extends Node

@export var arena_path: NodePath = ^".."

func _ready() -> void:
	var arena = get_node(arena_path)
	arena.weapon_fired.connect(func(): $Weapon.play())
	arena.spell_fired.connect(_on_spell)
	arena.fighter_hit.connect(func(team: int):
		if team == 0:
			$Damage.play()
		else:
			$Hit.play())
	arena.bomb_exploded.connect(func(): $Explosion.play())
	arena.tile_collapsed.connect(func(): $Collapse.play())
	arena.get_node("Fields").visual_impact.connect(_on_impact)

func _on_spell(effect: int) -> void:
	# Projectile shots sound on launch, delayed fields on impact, never on windup.
	if effect not in [SpellCard.Effect.BOLT, SpellCard.Effect.BURST, SpellCard.Effect.SLASH]:
		$Cast.play()

func _on_impact(kind: StringName, _cells: Array[Vector2i], _team: int, _facing: int) -> void:
	match kind:
		&"slash":
			$Sword.play()
		&"blast", &"trap":
			$Explosion.play()

func _exit_tree() -> void:
	for player in get_children():
		player.stop()
		player.stream = null

func reset() -> void:
	for player in get_children():
		player.stop()
		player.stream_paused = false
