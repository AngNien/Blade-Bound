# Three health, and it keeps speeding up.
extends Ennemy

@export var acceleration := 9.0
@export var top_speed := 165.0


func think(dt: float, speed_up: float) -> void:
	chase(dt, minf(speed + age * acceleration, top_speed) * speed_up)
