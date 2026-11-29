# A walking shield: hit it from the side or back.
extends "res://scripts/enemies/sentry.gd"


func think(game, dt: float, speed_up: float) -> void:
	var dir: Vector2 = (game.player.position - position).normalized()
	if facing == Vector2.ZERO:
		facing = dir
	facing = facing.rotated(clampf(facing.angle_to(dir), -turn_speed * dt, turn_speed * dt))
	get_node("Shield").rotation = facing.angle()
	position += facing * speed * speed_up * dt
