extends "res://scripts/enemies/enemy.gd"

## Match this to the RangeRing line.
@export var intercept_range := 170.0
@export var recharge := 3.5


func think(game, dt: float, _speed_up: float) -> void:
	keep_distance(game, 230.0, 330.0, speed * dt)
	var dir: Vector2 = (game.player.position - position).normalized()
	position += dir.orthogonal() * 55.0 * dt
	get_node("RangeRing").visible = charge <= 0.0


func intercept(from: Vector2, to: Vector2):
	if charge > 0.0:
		return null
	var closest := Geometry2D.get_closest_point_to_segment(position, from, to)
	if closest.distance_to(position) >= intercept_range:
		return null
	charge = recharge
	get_node("RangeRing").visible = false
	return closest
