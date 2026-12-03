## Has three health and keeps speeding up the longer it lives.
extends Ennemy

## Speed gained per second of [member Ennemy.age], in pixels per second.
@export var acceleration := 9.0
## Highest base speed in pixels per second before the wave multiplier.
@export var top_speed := 165.0


## Chases the player at the growing speed, capped at [member top_speed], times [param speed_up].
func think(dt: float, speed_up: float) -> void:
	chase(dt, minf(speed + age * acceleration, top_speed) * speed_up)
