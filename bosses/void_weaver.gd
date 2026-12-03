## Boss: the Void Weaver. It is only open while its beams are firing.
## Weave between them to strike. A hit shuts the beams down, and the next sweep is faster.
extends Boss

## Seconds the beams are shown as thin warnings before firing.
@export var warn_time := 1.6
## Seconds the beams fire, which is when it can be hurt.
@export var fire_time := 3.6
## Seconds of rest with no beams at the end of each cycle.
@export var rest_time := 1.4
## How fast the beams turn while firing, in radians per second.
@export var turn_speed := 0.5
## Each hit makes the beams this much faster (0.12 = 12%).
@export var speed_per_hit := 0.12
## Half-width in pixels of the damaging beams. Drawn lines are twice this wide while firing.
@export var beam_width := 9.0

## Seconds into the current warn, fire and rest cycle.
var cycle_time := 0.0
## Current rotation of the four beams, in radians.
var beam_angle := 0.0
## Turn direction of the beams, [code]1.0[/code] or [code]-1.0[/code]. It flips each cycle.
var turn_sign := 1.0
## Hits taken so far. Each one speeds up the beams.
var hits := 0
## [code]true[/code] while the beams are firing.
var firing := false


## Chases the player and advances the cycle. At the start of each cycle it flips the turn direction, aims the beams 45 degrees from the player and sprays 10 bullets. While firing it turns four beams 90 degrees apart and damages the player along each.
func think(dt: float, _speed_up: float) -> void:
	chase(dt, speed)
	cycle_time += dt
	if cycle_time > warn_time + fire_time + rest_time:
		cycle_time = 0.0
		turn_sign = -turn_sign
		beam_angle = direction_to_player().angle() + PI / 4.0
		spray(10, 190.0)
	firing = cycle_time > warn_time and cycle_time <= warn_time + fire_time
	if firing:
		beam_angle += turn_speed * (1.0 + speed_per_hit * hits) * turn_sign * dt
	var beams: Node2D = get_node("Beams")
	beams.visible = cycle_time <= warn_time + fire_time
	beams.rotation = beam_angle
	beams.modulate.a = 1.0 if firing else 0.35
	for i in beams.get_child_count():
		var beam: Line2D = beams.get_child(i)
		beam.width = beam_width * 2.0 if firing else 2.0
		if firing:
			var end: Vector2 = position + Vector2.from_angle(beam_angle + TAU * i / 4.0) * 1400.0
			Field.beam_hit(position, end, beam_width)
	show_rings(is_vulnerable())


## Returns [code]true[/code] while the beams are [member firing].
func is_open() -> bool:
	return firing


## Counts the hit, starts the guard time and jumps to the rest part of the cycle, hiding the beams.
func on_damaged() -> void:
	hits += 1
	guard = guard_time
	# Jump to the rest part of the cycle.
	cycle_time = warn_time + fire_time
	firing = false
	get_node("Beams").visible = false
	show_rings(false)
