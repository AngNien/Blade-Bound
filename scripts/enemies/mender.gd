# Gives another enemy +1 health.
extends "res://scripts/enemies/enemy.gd"

@export var heal_interval := 3.5
@export var heal_range := 320.0


func think(game, dt: float, speed_up: float) -> void:
	keep_distance(game, 320.0, 470.0, speed * speed_up * dt)
	cooldown -= dt
	if cooldown > 0.0:
		return
	cooldown = heal_interval
	for other in game.enemies:
		if other != self and not other.dead and not other.is_boss and other.hp <= other.max_hp \
				and other.has_node("BuffRing") and not other.get_node("BuffRing").visible \
				and other.position.distance_to(position) < heal_range:
			other.hp = other.max_hp + 1
			other.get_node("BuffRing").visible = true
			game.effects.slash(position, other.position, Color(0.4, 1.0, 0.5), 5.0, 0.4)
			return
