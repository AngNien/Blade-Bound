# Lobs a delayed blast onto the player's position.
extends Kiter

@export var reload := 3.6
@export var blast_radius := 85.0
@export var fuse := 1.2


func think(game, dt: float, speed_up: float) -> void:
	hold_distance(game, speed * speed_up * dt)
	if count_down(dt, reload):
		game.add_bomb(game.player.position, fuse, blast_radius, false)
		game.audio.play("shoot", 0.5)
