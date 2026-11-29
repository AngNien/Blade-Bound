extends "res://scripts/enemies/enemy.gd"

@export var bullet_speed := 980.0
@export var reload := 3.4

var aim_dir := Vector2.DOWN


func think(game, dt: float, _speed_up: float) -> void:
	keep_distance(game, 380.0, 560.0, speed * dt)
	cooldown -= dt
	# The aim locks shortly before the shot, so a late blink dodges it.
	if cooldown > 0.35:
		aim_dir = (game.player.position - position).normalized()
	if cooldown <= 0.0:
		cooldown = reload
		game.shoot(position, aim_dir * bullet_speed)
		game.audio.play("shoot", 0.8)
	var alpha := 0.0
	if cooldown < 1.3:
		alpha = 0.9 if cooldown <= 0.35 else 0.3
	show_line(aim_dir, 1300.0, alpha)
