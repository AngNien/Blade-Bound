# Circles the player while closing in.
extends Ennemy


func think(dt: float, speed_up: float) -> void:
	var offset: Vector2 = position - Field.player.position
	var inward := -offset.normalized()
	position += (inward.orthogonal() * speed + inward * 55.0) * speed_up * dt
