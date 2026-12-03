## Keeps its distance, aims a beam at the player, locks it and then fires along the whole line.
extends Kiter

## Seconds the beam follows the player before locking.
@export var aim_time := 1.3
## Seconds the aim stays locked before the beam fires.
@export var lock_time := 0.5
## Width of the damaging beam in pixels.
@export var beam_width := 10.0

## Current aim direction. It follows the player until the lock.
var aim_dir := Vector2.DOWN
## Seconds until the next beam fires.
var timer := 0.0
## [code]true[/code] once the first timer has been set on the first think.
var started := false


## Holds its distance, aims, locks and fires a 1400 pixel beam. The line is faint while aiming and bright while locked.
func think(dt: float, speed_up: float) -> void:
	if not started:
		started = true
		timer = aim_time + lock_time + 0.8
	hold_distance(speed * speed_up * dt)
	timer -= dt
	if timer > lock_time:
		aim_dir = direction_to_player()
	if timer <= 0.0:
		var end: Vector2 = position + aim_dir * 1400.0
		Field.beam_hit(position, end, beam_width)
		Field.effects.slash(position, end, burst_color, 24.0, 0.25)
		Audio.play("shoot", 0.45)
		timer = aim_time + lock_time + 1.4
	var alpha := 0.0
	if timer <= aim_time + lock_time:
		alpha = 0.9 if timer <= lock_time else 0.3
	show_line(aim_dir, 1400.0, alpha)
