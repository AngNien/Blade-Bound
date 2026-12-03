## Base class for the seven bosses.
## A boss can only be hurt when it is open and not guarding. Each boss script decides what "open" means by overriding [method is_open]. [method scale_boss] adjusts its health, speed and rewards for later waves and cycles.
extends Ennemy
class_name Boss

## Seconds it can't be hurt after taking a hit. Set in each boss scene.
@export var guard_time := 1.0

## On a second cycle bosses act faster (movement, timers and attacks).
var rage := 1.0
## Seconds left before it can be hurt again.
var guard := 0.0
## Seconds left in the current opening.
var open_left := 0.0


## Scales this boss for a wave and cycle. Health becomes [member Ennemy.max_hp] times (1 + 0.6 per [param cycle]), [member rage] rises by 0.2 per cycle (up to 4 cycles), and points, XP and gold grow with [param wave].
func scale_boss(wave: int, cycle: int) -> void:
	hp = roundi(max_hp * (1.0 + 0.6 * cycle))
	rage = 1.0 + 0.2 * mini(cycle, 4)
	points = 300 + 20 * wave
	xp_value = 12 + wave
	gold_value = 30 + 4 * wave


## Returns [member rage], so the boss's own clock runs faster on later cycles.
func think_rate() -> float:
	return rage


## Counts [member guard] and [member open_left] down by [param dt]. These use the time before [member rage] is applied, so later cycles don't shorten the player's openings.
func _tick_timers(dt: float) -> void:
	guard = maxf(0.0, guard - dt)
	open_left = maxf(0.0, open_left - dt)


## Whether the boss's weak point is available, ignoring the guard.
func is_open() -> bool:
	return true


## Whether a hit would hurt right now.
func is_vulnerable() -> bool:
	return guard <= 0.0 and is_open()


## Returns [code]true[/code] while a hit would not hurt, the opposite of [method is_vulnerable].
func is_armored() -> bool:
	return not is_vulnerable()


## Shows the white guard ring when [param open] is [code]false[/code] and the gold open ring when it is [code]true[/code].
func show_rings(open: bool) -> void:
	get_node("GuardRing").visible = not open
	get_node("OpenRing").visible = open
