# Sidesteps the first blade that comes close, then needs to recharge.
extends "res://scripts/enemies/enemy.gd"

@export var dodge_range := 90.0
@export var dodge_recharge := 3.0

var arena := Rect2()


func think(game, dt: float, speed_up: float) -> void:
	arena = game.ARENA.grow(-radius)
	chase(game, dt, speed * speed_up)
	get_node("ReadyRing").visible = charge <= 0.0


# Never stops the blade; it just moves out of the way.
func intercept(from: Vector2, to: Vector2):
	if charge > 0.0 or arena.size == Vector2.ZERO:
		return null
	var closest := Geometry2D.get_closest_point_to_segment(position, from, to)
	if closest.distance_to(position) < dodge_range:
		charge = dodge_recharge
		var side := (to - from).normalized().orthogonal()
		if side.dot(position - closest) < 0.0:
			side = -side
		position = (position + side * 130.0).clamp(arena.position, arena.end)
		get_node("ReadyRing").visible = false
	return null
