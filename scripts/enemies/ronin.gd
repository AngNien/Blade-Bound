# Boss: chains very fast dashes and can't be hurt. Strike him in the middle of a
# dash to parry it. He staggers, and your next hit takes one health.
extends Boss

## Dashes in a row before he stops to rest.
@export var chain_length := 3
## Warning before each following dash in a chain.
@export var chain_windup := 0.45
## How long you have to strike after a parry.
@export var stagger_time := 2.5

var dash: DashAttack


func setup() -> void:
	super()
	dash = get_node("DashAttack")


func think(dt: float, _speed_up: float) -> void:
	if dash.state == "stagger":
		dash.hide_line(self)
		if open_left <= 0.0:
			_recover(dash.rest_time)
	elif dash.step(self, dt, speed):
		Field.ring_shot(position, 8, dash.aim_dir.angle(), 240.0)
		dash.chain(chain_length, chain_windup)
	show_rings(is_open())


func _recover(time: float) -> void:
	dash.start("rest", time)
	open_left = 0.0
	dash.chained = 0


func blade_contact() -> String:
	if not dash.try_parry(self, stagger_time, 80.0, 90.0):
		return ""
	show_rings(true)
	return "counter"


func is_open() -> bool:
	return dash.state == "stagger"


func is_harmless() -> bool:
	return is_open() or guard > 0.0


func on_damaged() -> void:
	guard = guard_time
	_recover(guard_time + 0.4)
	show_rings(false)
