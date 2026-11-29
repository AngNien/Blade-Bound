# Final boss: cycles through shooting, charging and summoning.
extends "res://scripts/enemies/dasher.gd"

@export var minion_scene: PackedScene
@export var phase_time := 6.0

var phase := 0
var phase_left := 6.0
var volley := 0.0


func think(game, dt: float, _speed_up: float) -> void:
	phase_left -= dt
	if phase_left <= 0.0:
		phase_left = phase_time
		phase = (phase + 1) % 3
		mode = "move"
		timer = 0.5
		if phase == 2 and game.enemies.size() + game.newborn.size() < 16:
			for i in 4:
				var offset := Vector2.from_angle(TAU * i / 4.0) * 110.0
				game.add_enemy(minion_scene, game.inside(position + offset))
	if phase == 1:
		dash_step(game, dt, speed)
		return
	show_line(aim_dir, line_length, 0.0)
	chase(game, dt, speed)
	volley -= dt
	if volley <= 0.0:
		volley = 1.5 if phase == 0 else 2.6
		game.ring_shot(position, 14 if phase == 0 else 8, randf() * TAU, 210.0)
