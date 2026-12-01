extends Kiter

@export var reload := 3.0
@export var spread := 0.28


func think(game, dt: float, speed_up: float) -> void:
	hold_distance(game, speed * speed_up * dt)
	var dir := direction_to_player(game)
	if count_down(dt, reload):
		for i in [-1, 0, 1]:
			game.shoot(position, dir.rotated(spread * i) * 270.0)
		game.audio.play("shoot", 0.75)
	show_line(dir, 120.0, 0.6 if cooldown < 0.6 else 0.0)
