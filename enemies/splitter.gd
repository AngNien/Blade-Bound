## Walks at the player and splits into two smaller enemies when it dies.
extends Chaser

## The enemy scene spawned on each side when it dies.
@export var child_scene: PackedScene


## Spawns two [member child_scene] enemies beside it. They are given [param attack] as their hit id so the attack that split it doesn't also kill them.
func on_death(attack: int) -> void:
	for child in spawn_pair(child_scene, 34.0):
		# The attack that split us must not also kill the children.
		child.hit_id = attack
