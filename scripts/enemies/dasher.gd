# Walks, winds up (showing a line), dashes in a straight line, rests.
extends "res://scripts/enemies/enemy.gd"

@export var dash_speed := 760.0
@export var windup_time := 0.65
@export var dash_time := 0.42
@export var rest_time := 1.0
@export var line_length := 320.0

var mode := "move"
var timer := 1.5
var aim_dir := Vector2.DOWN


func think(game, dt: float, speed_up: float) -> void:
	dash_step(game, dt, speed * speed_up)


func dash_step(game, dt: float, walk: float) -> void:
	timer -= dt
	match mode:
		"move":
			chase(game, dt, walk)
			if timer <= 0.0:
				mode = "wind"
				timer = windup_time
		"wind":
			if timer > 0.25:
				aim_dir = (game.player.position - position).normalized()
			if timer <= 0.0:
				mode = "dash"
				timer = dash_time
		"dash":
			position += aim_dir * dash_speed * dt
			if timer <= 0.0:
				mode = "rest"
				timer = rest_time
		"rest":
			if timer <= 0.0:
				mode = "move"
				timer = randf_range(0.8, 1.6)
	show_line(aim_dir, line_length, 0.55 if mode == "wind" else 0.0)
