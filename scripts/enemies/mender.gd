# Gives another enemy +1 health.
extends Kiter

@export var heal_interval := 3.5
@export var heal_range := 320.0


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
