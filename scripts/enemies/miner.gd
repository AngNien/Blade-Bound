extends "res://scripts/enemies/enemy.gd"

@export var mine_interval := 2.8


func think(game, dt: float, _speed_up: float) -> void:
	var dir: Vector2 = (game.player.position - position).normalized()
	position += dir.rotated(PI / 2.0 + sin(age) * 0.6) * speed * dt
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = mine_interval
		game.drop_mine(position)
