extends "res://scripts/enemies/enemy.gd"

@export var ring_interval := 2.4
@export var ring_bullets := 12
@export var bullet_speed := 220.0


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = ring_interval
		game.ring_shot(position, ring_bullets, randf() * TAU, bullet_speed)
	var warning: Node2D = get_node("Warning")
	warning.visible = cooldown < 0.6
	warning.scale = Vector2.ONE * (1.0 + maxf(cooldown, 0.0))
