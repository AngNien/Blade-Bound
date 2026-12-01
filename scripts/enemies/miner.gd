extends Ennemy

@export var mine_interval := 2.8


func think(game, dt: float, _speed_up: float) -> void:
	var dir := direction_to_player(game)
	position += dir.rotated(PI / 2.0 + sin(age) * 0.6) * speed * dt
	if count_down(dt, mine_interval):
		game.drop_mine(position)
