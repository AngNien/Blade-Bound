# Drains your focus while you are inside its ring.
extends "res://scripts/enemies/enemy.gd"

@export var drain_range := 200.0
@export var drain_rate := 0.45


func think(game, dt: float, speed_up: float) -> void:
	chase(game, dt, speed * speed_up)
	var offset: Vector2 = game.player.position - position
	var link: Line2D = get_node("Link")
	link.visible = offset.length() < drain_range
	if link.visible:
		link.points = PackedVector2Array([Vector2.ZERO, offset])
		game.focus = maxf(0.0, game.focus - drain_rate * dt)
