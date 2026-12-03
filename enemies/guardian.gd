## A walking shield: it keeps turning toward the player and walks in the direction it faces, so it must be hit from the side or back. It does not shoot.
extends Sentry


## Turns the shield toward the player and walks along the shield's facing at [member Ennemy.speed] times [param speed_up].
func think(dt: float, speed_up: float) -> void:
	_track_player(dt)
	position += shield.facing * speed * speed_up * dt
