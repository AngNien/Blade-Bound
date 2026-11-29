# Walks straight at the player.
extends Ennemy
class_name Chaser


func think(game, dt: float, speed_up: float) -> void:
	chase(game, dt, speed * speed_up)
