# Three health, and it keeps speeding up.
extends "res://scripts/enemies/enemy.gd"

@export var acceleration := 9.0
@export var top_speed := 165.0


func think(game, dt: float, speed_up: float) -> void:
	chase(game, dt, minf(speed + age * acceleration, top_speed) * speed_up)
