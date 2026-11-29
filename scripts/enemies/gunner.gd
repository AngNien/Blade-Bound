extends "res://scripts/enemies/enemy.gd"

@export var bullet_speed := 320.0
@export var nearest := 250.0
@export var farthest := 380.0


func think(game, dt: float, speed_up: float) -> void:
	keep_distance(game, nearest, farthest, speed * speed_up * dt)
	var dir: Vector2 = (game.player.position - position).normalized()
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = randf_range(2.2, 3.0)
		game.shoot(position, dir * bullet_speed)
		game.audio.play("shoot", randf_range(0.9, 1.1))
	show_line(dir, 150.0, 0.5 if cooldown < 0.55 else 0.0)
