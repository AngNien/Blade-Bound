# Lobs a delayed blast onto the player's position.
extends Kiter

@export var reload := 3.6
@export var blast_radius := 85.0
@export var fuse := 1.2


func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	if count_down(dt, reload):
		Field.add_bomb(Field.player.position, fuse, blast_radius, false)
		Audio.play("shoot", 0.5)
