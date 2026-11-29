extends "res://scripts/enemies/enemy.gd"

@export var trigger_distance := 95.0

var fuse := -1.0


func think(game, dt: float, speed_up: float) -> void:
	if fuse < 0.0:
		chase(game, dt, speed * speed_up)
		if position.distance_to(game.player.position) < trigger_distance:
			fuse = game.bomb_fuse
	else:
		fuse -= dt
		if fuse <= 0.0:
			dead = true
			game.add_bomb(position, 0.0, game.bomb_radius, false)
	var area: Node2D = get_node("BlastArea")
	area.visible = fuse >= 0.0
	area.scale = Vector2.ONE * (game.bomb_radius / 100.0)


# Killed by the player: it still explodes, after a delay.
func on_death(game, _attack: int) -> void:
	game.add_bomb(position, game.bomb_fuse, game.bomb_radius, false)
