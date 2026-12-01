# Base for the seven bosses. A boss can only be hurt when it is open and not
# guarding. Each boss script decides what "open" means by overriding is_open().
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


func scale_boss(wave: int, cycle: int) -> void:
	hp = roundi(max_hp * (1.0 + 0.6 * cycle))
	rage = 1.0 + 0.2 * mini(cycle, 4)
	points = 300 + 20 * wave
	xp_value = 12 + wave
	gold_value = 30 + 4 * wave


func think_rate() -> float:
	return rage


# These use the time before rage, so later cycles don't shorten your openings.
func _tick_timers(dt: float) -> void:
	guard = maxf(0.0, guard - dt)
	open_left = maxf(0.0, open_left - dt)


## Whether the boss's weak point is available, ignoring the guard.
func is_open() -> bool:
	return true


## Whether a hit would hurt right now.
func is_vulnerable() -> bool:
	return guard <= 0.0 and is_open()


func is_armored(_game) -> bool:
	return not is_vulnerable()


# White ring: guarded. Gold ring: open.
func show_rings(open: bool) -> void:
	get_node("GuardRing").visible = not open
	get_node("OpenRing").visible = open
