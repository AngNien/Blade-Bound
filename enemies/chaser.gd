## Walks straight at the player. It is the base for many enemies that add an extra ability.
extends Ennemy
class_name Chaser


## Chases the player at [member Ennemy.speed] times [param speed_up].
func think(dt: float, speed_up: float) -> void:
	chase(dt, speed * speed_up)
