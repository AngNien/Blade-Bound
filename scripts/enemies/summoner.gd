extends Kiter

@export var minion_scene: PackedScene
@export var summon_interval := 4.0


func think(game, dt: float, speed_up: float) -> void:
	hold_distance(game, speed * speed_up * dt)
	if count_down(dt, summon_interval) and game.enemies.size() + game.newborn.size() < 22:
		spawn_pair(game, minion_scene, 44.0)
