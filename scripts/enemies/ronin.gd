# Boss: dashes three times, then rests with its guard down.
extends "res://scripts/enemies/dasher.gd"

var dashes := 0


func think(game, dt: float, _speed_up: float) -> void:
	var before := mode
	dash_step(game, dt, speed)
	if before == "dash" and mode == "rest":
		game.ring_shot(position, 8, aim_dir.angle(), 240.0)
		dashes += 1
		if dashes % 3 != 0:
			mode = "wind"
			timer = 0.45
	get_node("OpenRing").visible = mode == "rest"
	get_node("GuardRing").visible = mode != "rest"


func is_armored(_game) -> bool:
	return mode != "rest"
