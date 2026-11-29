# Zigzags toward the player.
extends "res://scripts/enemies/enemy.gd"

@export var weave_speed := 190.0


func think(game, dt: float, speed_up: float) -> void:
	var dir: Vector2 = (game.player.position - position).normalized()
	position += (dir * speed * speed_up + dir.orthogonal() * sin(age * 5.0) * weave_speed) * dt
