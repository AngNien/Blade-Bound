# Fires a rotating cross of shots.
extends "res://scripts/enemies/enemy.gd"

@export var shot_interval := 1.3

var turn := 0.0


func think(game, dt: float, speed_up: float) -> void:
	chase(game, dt, speed * speed_up)
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = shot_interval
		turn += 0.4
		game.ring_shot(position, 4, turn, 200.0)
