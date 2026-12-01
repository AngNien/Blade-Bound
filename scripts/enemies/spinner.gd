# Fires a rotating cross of shots.
extends Chaser

@export var shot_interval := 1.3

var turn := 0.0


func think(game, dt: float, speed_up: float) -> void:
	super(game, dt, speed_up)
	if count_down(dt, shot_interval):
		turn += 0.4
		game.ring_shot(position, 4, turn, 200.0)
