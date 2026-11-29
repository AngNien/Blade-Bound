extends "res://scripts/enemies/enemy.gd"

@export var minion_scene: PackedScene
@export var summon_interval := 4.0


func think(game, dt: float, speed_up: float) -> void:
	keep_distance(game, 300.0, 460.0, speed * speed_up * dt)
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = summon_interval
		if game.enemies.size() + game.newborn.size() < 22:
			for side in [-1.0, 1.0]:
				game.add_enemy(minion_scene, game.inside(position + Vector2(side * 44.0, 0.0)))
