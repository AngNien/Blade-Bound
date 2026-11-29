# Fades in and out. It can't be hurt while faded.
extends "res://scripts/enemies/enemy.gd"

@export var solid_time := 2.2
@export var faded_time := 1.4


func _faded() -> bool:
	return fmod(age, solid_time + faded_time) > solid_time


func think(game, dt: float, speed_up: float) -> void:
	chase(game, dt, speed * speed_up)
	modulate.a = 0.25 if _faded() else 1.0


func is_armored(_game) -> bool:
	return _faded()
