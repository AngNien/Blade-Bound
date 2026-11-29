# Circles the player while closing in.
extends "res://scripts/enemies/enemy.gd"


func think(game, dt: float, speed_up: float) -> void:
	var offset: Vector2 = position - game.player.position
	var inward := -offset.normalized()
	position += (inward.orthogonal() * speed + inward * 55.0) * speed_up * dt
