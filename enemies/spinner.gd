## Walks at the player and fires a rotating cross of four shots.
extends Chaser

## Seconds between shots.
@export var shot_interval := 1.3

## Current rotation of the cross in radians. It grows by 0.4 after each shot.
var turn := 0.0


## Chases and, every [member shot_interval] seconds, fires four bullets at 200 pixels per second and turns the cross.
func think(dt: float, speed_up: float) -> void:
	super(dt, speed_up)
	if count_down(dt, shot_interval):
		turn += 0.4
		Field.ring_shot(position, 4, turn, 200.0)
