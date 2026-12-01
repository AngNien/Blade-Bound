extends Chaser

@export var child_scene: PackedScene


func on_death(game, attack: int) -> void:
	for child in spawn_pair(game, child_scene, 34.0):
		# The attack that split us must not also kill the children.
		child.hit_id = attack
