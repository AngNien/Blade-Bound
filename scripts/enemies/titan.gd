# Boss: shells the arena with delayed blasts.
extends "res://scripts/enemies/enemy.gd"

@export var volley_interval := 2.8
@export var blast_radius := 95.0

var volleys := 0


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = volley_interval
		volleys += 1
		game.add_bomb(game.player.position, 1.3, blast_radius, false)
		for i in 3:
			var offset := Vector2.from_angle(randf() * TAU) * randf_range(140.0, 300.0)
			game.add_bomb(game.inside(game.player.position + offset), 1.5 + 0.2 * i, blast_radius, false)
		if volleys % 3 == 0:
			game.ring_shot(position, 14, randf() * TAU, 210.0)
