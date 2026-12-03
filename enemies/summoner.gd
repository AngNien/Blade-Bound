## Keeps its distance and summons pairs of minions.
extends Kiter

## The enemy scene it summons.
@export var minion_scene: PackedScene
## Seconds between summons.
@export var summon_interval := 4.0


## Holds its distance and spawns a pair of minions every [member summon_interval] seconds, unless 22 or more enemies are already present or being born.
func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	if count_down(dt, summon_interval) and Field.enemies.size() + Field.newborn.size() < 22:
		spawn_pair(minion_scene, 44.0)
