# A walking shield: hit it from the side or back.
extends Sentry


func think(game, dt: float, speed_up: float) -> void:
	_track_player(game, dt)
	position += shield.facing * speed * speed_up * dt
