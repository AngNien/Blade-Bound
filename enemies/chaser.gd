# Walks straight at the player.
extends Ennemy
class_name Chaser


func think(dt: float, speed_up: float) -> void:
	chase(dt, speed * speed_up)
