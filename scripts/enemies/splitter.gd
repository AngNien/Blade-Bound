extends "res://scripts/enemies/chaser.gd"

@export var child_scene: PackedScene


func on_death(game, attack: int) -> void:
	for side in [-1.0, 1.0]:
		var child = game.add_enemy(child_scene, game.inside(position + Vector2(side * 34.0, 0.0)))
		# The attack that split us must not also kill the children.
		child.hit_id = attack
