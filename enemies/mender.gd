## Keeps its distance and gives one nearby enemy +1 health at a time.
extends Kiter

## Seconds between buffs.
@export var heal_interval := 3.5
## Distance in pixels within which it can buff another enemy.
@export var heal_range := 320.0


## Holds its distance and, every [member heal_interval] seconds, buffs the first other enemy in range that can be buffed, with a green line effect.
func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	if not count_down(dt, heal_interval):
		return
	for other in Field.enemies:
		if other != self and not other.dead and other.can_be_buffed() \
				and other.position.distance_to(position) < heal_range:
			other.buff()
			Field.effects.slash(position, other.position, Color(0.4, 1.0, 0.5), 5.0, 0.4)
			return
