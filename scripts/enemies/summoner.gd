extends Kiter

@export var minion_scene: PackedScene
@export var summon_interval := 4.0


func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	if count_down(dt, summon_interval) and Field.enemies.size() + Field.newborn.size() < 22:
		spawn_pair(minion_scene, 44.0)
