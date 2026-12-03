## Keeps its distance and fires a very fast bullet along a long warning line. The aim locks shortly before the shot, so a late blink dodges it.
extends Kiter

## Speed of its bullet in pixels per second.
@export var bullet_speed := 980.0
## Seconds between shots.
@export var reload := 3.4

## Current aim direction. It follows the player until just before the shot.
var aim_dir := Vector2.DOWN


## Holds its distance, aims, shoots and shows the aim line (faint at first, bright once locked).
func think(dt: float, _speed_up: float) -> void:
	hold_distance(speed * dt)
	cooldown -= dt
	# The aim locks shortly before the shot, so a late blink dodges it.
	if cooldown > 0.35:
		aim_dir = direction_to_player()
	if cooldown <= 0.0:
		cooldown = reload
		Field.shoot(position, aim_dir * bullet_speed)
		Audio.play("shoot", 0.8)
	var alpha := 0.0
	if cooldown < 1.3:
		alpha = 0.9 if cooldown <= 0.35 else 0.3
	show_line(aim_dir, 1300.0, alpha)
