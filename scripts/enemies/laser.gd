# Aims a beam, locks it, then fires along the whole line.
extends "res://scripts/enemies/enemy.gd"

@export var aim_time := 1.3
@export var lock_time := 0.5
@export var beam_width := 10.0

var aim_dir := Vector2.DOWN
var timer := 0.0
var started := false


func think(game, dt: float, speed_up: float) -> void:
	if not started:
		started = true
		timer = aim_time + lock_time + 0.8
	keep_distance(game, 300.0, 520.0, speed * speed_up * dt)
	timer -= dt
	if timer > lock_time:
		aim_dir = (game.player.position - position).normalized()
	if timer <= 0.0:
		var end: Vector2 = position + aim_dir * 1400.0
		game.beam_hit(position, end, beam_width)
		game.effects.slash(position, end, burst_color, 24.0, 0.25)
		game.audio.play("shoot", 0.45)
		timer = aim_time + lock_time + 1.4
	var alpha := 0.0
	if timer <= aim_time + lock_time:
		alpha = 0.9 if timer <= lock_time else 0.3
	show_line(aim_dir, 1400.0, alpha)
