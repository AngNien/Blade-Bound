## Keeps its distance and fires a spread of three bullets.
extends Kiter

## Seconds between volleys.
@export var reload := 3.0
## Angle in radians between neighbouring bullets.
@export var spread := 0.28


## Holds its distance and fires three bullets at 270 pixels per second. The aim line shows in the last 0.6 seconds before a volley.
func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	var dir := direction_to_player()
	if count_down(dt, reload):
		for i in [-1, 0, 1]:
			Field.shoot(position, dir.rotated(spread * i) * 270.0)
		Audio.play("shoot", 0.75)
	show_line(dir, 120.0, 0.6 if cooldown < 0.6 else 0.0)
