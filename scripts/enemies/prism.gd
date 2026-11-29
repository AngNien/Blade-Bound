# Boss: spiral shots; teleports on a timer and whenever it is hit.
extends "res://scripts/enemies/enemy.gd"

@export var shot_interval := 0.34
@export var blink_interval := 5.0

var spiral := 0.0
var blink_timer := 1.5


func think(game, dt: float, _speed_up: float) -> void:
	spiral += 1.1 * dt
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = shot_interval
		game.ring_shot(position, 3, spiral, 200.0)
	blink_timer -= dt
	if blink_timer <= 0.0:
		blink_timer = blink_interval
		cooldown = 1.2
		_teleport(game)


func on_damaged(game) -> void:
	_teleport(game)


func _teleport(game) -> void:
	game.effects.burst(position, burst_color, 20, 350.0)
	var box: Rect2 = game.ARENA.grow(-90.0)
	for attempt in 20:
		position = Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		if position.distance_to(game.player.position) > 330.0:
			break
	age = 0.0
	game.effects.burst(position, burst_color, 20, 350.0)
