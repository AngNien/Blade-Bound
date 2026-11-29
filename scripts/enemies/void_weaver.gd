# Boss: a rotating cross of beams. Thin lines warn, thick lines hurt.
extends "res://scripts/enemies/enemy.gd"

@export var warn_time := 1.6
@export var fire_time := 3.2
@export var rest_time := 1.6
@export var turn_speed := 0.55
@export var beam_width := 9.0

var cycle_time := 0.0
var beam_angle := 0.0
var turn_sign := 1.0


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	cycle_time += dt
	var firing := cycle_time > warn_time and cycle_time <= warn_time + fire_time
	if cycle_time > warn_time + fire_time + rest_time:
		cycle_time = 0.0
		turn_sign = -turn_sign
		beam_angle = (game.player.position - position).angle() + PI / 4.0
		game.ring_shot(position, 10, randf() * TAU, 190.0)
	if firing:
		beam_angle += turn_speed * turn_sign * dt
	var beams: Node2D = get_node("Beams")
	beams.visible = cycle_time <= warn_time + fire_time
	beams.rotation = beam_angle
	beams.modulate.a = 1.0 if firing else 0.35
	for i in beams.get_child_count():
		var beam: Line2D = beams.get_child(i)
		beam.width = beam_width * 2.0 if firing else 2.0
		if firing:
			var end: Vector2 = position + Vector2.from_angle(beam_angle + TAU * i / 4.0) * 1400.0
			game.beam_hit(position, end, beam_width)
