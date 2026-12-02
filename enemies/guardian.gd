# A walking shield: hit it from the side or back.
extends Sentry


func think(dt: float, speed_up: float) -> void:
	_track_player(dt)
	position += shield.facing * speed * speed_up * dt
