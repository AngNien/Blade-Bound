extends "res://scripts/enemies/enemy.gd"

@export var reload := 3.0
@export var spread := 0.28


func think(game, dt: float, speed_up: float) -> void:
	keep_distance(game, 200.0, 300.0, speed * speed_up * dt)
	var dir: Vector2 = (game.player.position - position).normalized()
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = reload
		for i in [-1, 0, 1]:
			game.shoot(position, dir.rotated(spread * i) * 270.0)
		game.audio.play("shoot", 0.75)
	show_line(dir, 120.0, 0.6 if cooldown < 0.6 else 0.0)
