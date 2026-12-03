## Moves sideways around the player in a wobbling path and drops mines.
extends Ennemy

## Seconds between dropped mines.
@export var mine_interval := 2.8


## Circles the player at [member Ennemy.speed] and drops a mine every [member mine_interval] seconds.
func think(dt: float, _speed_up: float) -> void:
	var dir := direction_to_player()
	position += dir.rotated(PI / 2.0 + sin(age) * 0.6) * speed * dt
	if count_down(dt, mine_interval):
		Field.drop_mine(position)
