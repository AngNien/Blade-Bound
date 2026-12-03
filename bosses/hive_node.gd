## A node that orbits the Hive Mother and keeps her armored.
## It is tied to her by a tether line and removes itself if she is gone.
extends Ennemy

## Distance in pixels from the hive at which it orbits.
@export var orbit_distance := 125.0

## The Hive Mother this node belongs to. Set by her when spawned.
var hive = null
## Current angle around the hive, in radians.
var orbit_angle := 0.0
## How fast the angle changes, in radians per second.
var orbit_speed := 0.9


## Advances the orbit, places the node around the hive, redraws the tether line and keeps the node inside the arena. Marks itself dead if the hive is gone.
func think(dt: float, _speed_up: float) -> void:
	if is_gone(hive):
		dead = true
		return
	orbit_angle += orbit_speed * dt
	position = hive.position + Vector2.from_angle(orbit_angle) * orbit_distance
	var tether: Line2D = get_node("Tether")
	tether.points = PackedVector2Array([Vector2.ZERO, hive.position - position])
	# Keep inside the arena even when the hive is near a wall.
	position = Arena.inside(position)
