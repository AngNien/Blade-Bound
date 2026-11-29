# Lobs a delayed blast onto the player's position.
extends "res://scripts/enemies/enemy.gd"

@export var reload := 3.6
@export var blast_radius := 85.0
@export var fuse := 1.2


func think(game, dt: float, speed_up: float) -> void:
	keep_distance(game, 330.0, 500.0, speed * speed_up * dt)
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = reload
		game.add_bomb(game.player.position, fuse, blast_radius, false)
		game.audio.play("shoot", 0.5)
