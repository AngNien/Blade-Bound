# Orbits the Hive Mother and keeps her armored.
extends "res://scripts/enemies/enemy.gd"

@export var orbit_distance := 125.0

var hive = null
var orbit_angle := 0.0


func think(game, dt: float, _speed_up: float) -> void:
	if not is_instance_valid(hive) or hive.dead:
		dead = true
		return
	orbit_angle += 0.9 * dt
	position = hive.position + Vector2.from_angle(orbit_angle) * orbit_distance
	var tether: Line2D = get_node("Tether")
	tether.points = PackedVector2Array([Vector2.ZERO, hive.position - position])
	# Keep inside the arena even when the hive is near a wall.
	position = game.inside(position)
