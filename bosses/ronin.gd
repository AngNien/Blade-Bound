## Boss: the Crimson Ronin. He chains very fast dashes and can't be hurt.
## Strike him in the middle of a dash to parry it. He staggers, and your next hit takes one health.
extends Boss

## Dashes in a row before he stops to rest.
@export var chain_length := 3
## Warning before each following dash in a chain.
@export var chain_windup := 0.45
## How long you have to strike after a parry.
@export var stagger_time := 2.5

## The [DashAttack] component that drives his dashes. Found in [method setup].
var dash: DashAttack


## Finds the [DashAttack] child node.
func setup() -> void:
	super()
	dash = get_node("DashAttack")


## While staggered he waits for the opening to end, then recovers. Otherwise he runs the dash and, when a dash ends, fires a ring of 8 bullets and chains the next dash.
func think(dt: float, _speed_up: float) -> void:
	if dash.state == "stagger":
		dash.hide_line(self)
		if open_left <= 0.0:
			_recover(dash.rest_time)
	elif dash.step(self, dt, speed):
		Field.ring_shot(position, 8, dash.aim_dir.angle(), 240.0)
		dash.chain(chain_length, chain_windup)
	show_rings(is_open())


## Makes him rest for [param time] seconds, closes the opening and resets the dash chain.
func _recover(time: float) -> void:
	dash.start("rest", time)
	open_left = 0.0
	dash.chained = 0


## Handles the player's blade touching him. A hit during a dash is a parry: he staggers and [code]"counter"[/code] is returned. Otherwise returns an empty string.
func blade_contact() -> String:
	if not dash.try_parry(self, stagger_time, 80.0, 90.0):
		return ""
	show_rings(true)
	return "counter"


## Returns [code]true[/code] while he is staggered after a parry.
func is_open() -> bool:
	return dash.state == "stagger"


## Returns [code]true[/code] while touching him is safe: open or guarding.
func is_harmless() -> bool:
	return is_open() or guard > 0.0


## Starts the guard time and makes him rest a little longer than it.
func on_damaged() -> void:
	guard = guard_time
	_recover(guard_time + 0.4)
	show_rings(false)
