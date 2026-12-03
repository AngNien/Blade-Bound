## Component: walk, wind up (showing a line), dash in a straight line, rest. The enemy that has it calls [method step] every frame while it wants to dash.
extends Node
class_name DashAttack

## Speed while dashing, in pixels per second.
@export var dash_speed := 760.0
## Seconds of wind-up, with the aim line shown.
@export var windup_time := 0.65
## Seconds the dash lasts.
@export var dash_time := 0.42
## Seconds of rest after a dash.
@export var rest_time := 1.0
## Length of the aim line in pixels.
@export var line_length := 320.0

## "move", "wind", "dash", "rest", or "stagger" after a parry.
var state := "move"
## Seconds left in the current state.
var timer := 1.5
## Direction of the dash. It follows the player until the last 0.25 seconds of the wind-up.
var aim_dir := Vector2.DOWN
## Dashes finished in the current chain.
var chained := 0


## Advances the attack by [param dt] seconds for [param body]. [param walk] is the chase speed in the move state. Returns [code]true[/code] on the frame a dash ends.
func step(body: Ennemy, dt: float, walk: float) -> bool:
	var ended := false
	timer -= dt
	match state:
		"move":
			body.chase(dt, walk)
			if timer <= 0.0:
				start("wind", windup_time)
		"wind":
			if timer > 0.25:
				aim_dir = body.direction_to_player()
			if timer <= 0.0:
				start("dash", dash_time)
		"dash":
			body.position += aim_dir * dash_speed * dt
			if timer <= 0.0:
				start("rest", rest_time)
				ended = true
		"rest":
			if timer <= 0.0:
				start("move", randf_range(0.8, 1.6))
	body.show_line(aim_dir, line_length, 0.55 if state == "wind" else 0.0)
	return ended


## Switches to [param new_state] and sets the timer to [param time] seconds.
func start(new_state: String, time: float) -> void:
	state = new_state
	timer = time


## Call after a dash ends. Until [param length] dashes are done, it winds up again for [param windup] seconds instead of resting.
func chain(length: int, windup: float) -> void:
	chained += 1
	if chained % length != 0:
		start("wind", windup)


## Hides the aim line of [param body].
func hide_line(body: Ennemy) -> void:
	body.show_line(aim_dir, line_length, 0.0)


## A strike in the middle of a dash: [param boss] staggers and opens up for [param stagger_time] seconds, with a short player invulnerability and an effect [param text_height] pixels above it and a ring of size [param ring_size]. Returns [code]false[/code] if it is not dashing or the boss is guarding.
func try_parry(boss: Boss, stagger_time: float, text_height: float, ring_size: float) -> bool:
	if state != "dash" or boss.guard > 0.0:
		return false
	state = "stagger"
	boss.open_left = stagger_time
	Run.iframes = maxf(Run.iframes, 0.6)
	Field.effects.text(boss.position + Vector2(0, -text_height), "PARRIED! STRIKE NOW", Palette.GOLD, 32)
	Field.effects.ring(boss.position, ring_size, Palette.GOLD, 0.35)
	Audio.play("block", 1.6)
	return true
