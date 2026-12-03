## Zigzags toward the player.
extends Ennemy

## Sideways speed in pixels per second at the peak of the zigzag.
@export var weave_speed := 190.0


## Moves toward the player and swings sideways in a sine wave based on [member Ennemy.age].
func think(dt: float, speed_up: float) -> void:
	var dir := direction_to_player()
	position += (dir * speed * speed_up + dir.orthogonal() * sin(age * 5.0) * weave_speed) * dt
