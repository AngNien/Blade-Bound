# Component: walk, wind up (showing a line), dash in a straight line, rest.
# The enemy that has it calls step() every frame while it wants to dash.
extends Node
class_name DashAttack

@export var dash_speed := 760.0
@export var windup_time := 0.65
@export var dash_time := 0.42
@export var rest_time := 1.0
@export var line_length := 320.0

## "move", "wind", "dash", "rest", or "stagger" after a parry.
var state := "move"
var timer := 1.5
var aim_dir := Vector2.DOWN
## Dashes finished in the current chain.
var chained := 0


# Returns true on the frame a dash ends.
func step(body: Ennemy, game, dt: float, walk: float) -> bool:
	var ended := false
	timer -= dt
	match state:
		"move":
			body.chase(game, dt, walk)
			if timer <= 0.0:
				start("wind", windup_time)
		"wind":
			if timer > 0.25:
				aim_dir = body.direction_to_player(game)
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


func start(new_state: String, time: float) -> void:
	state = new_state
	timer = time


# Call after a dash ends. Until "length" dashes are done, it winds up again
# right away instead of resting.
func chain(length: int, windup: float) -> void:
	chained += 1
	if chained % length != 0:
		start("wind", windup)


func hide_line(body: Ennemy) -> void:
	body.show_line(aim_dir, line_length, 0.0)


# A strike in the middle of a dash: the boss staggers and opens up.
func try_parry(boss: Boss, game, stagger_time: float, text_height: float, ring_size: float) -> bool:
	if state != "dash" or boss.guard > 0.0:
		return false
	state = "stagger"
	boss.open_left = stagger_time
	game.iframes = maxf(game.iframes, 0.6)
	game.effects.text(boss.position + Vector2(0, -text_height), "PARRIED! STRIKE NOW", game.GOLD, 32)
	game.effects.ring(boss.position, ring_size, game.GOLD, 0.35)
	game.audio.play("block", 1.6)
	return true
