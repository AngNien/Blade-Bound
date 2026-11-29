# Walks straight at the player.
extends "res://scripts/enemies/enemy.gd"


func think(game, dt: float, speed_up: float) -> void:
	chase(game, dt, speed * speed_up)
