## Fades in and out while chasing. It can't be hurt while faded.
extends Chaser

## Seconds per cycle in which it is solid and can be hurt.
@export var solid_time := 2.2
## Seconds per cycle in which it is faded and can't be hurt.
@export var faded_time := 1.4


## Returns [code]true[/code] if the current point in the solid and faded cycle (based on [member Ennemy.age]) is in the faded part.
func _faded() -> bool:
	return fmod(age, solid_time + faded_time) > solid_time


## Chases and makes itself mostly transparent while faded.
func think(dt: float, speed_up: float) -> void:
	super(dt, speed_up)
	modulate.a = 0.25 if _faded() else 1.0


## Returns [code]true[/code] while faded, so hits do no damage.
func is_armored() -> bool:
	return _faded()
