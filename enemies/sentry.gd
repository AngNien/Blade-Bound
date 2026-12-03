## A turret behind a turning shield. It uses the [FrontShield] component and shoots in the direction the shield faces.
extends Ennemy
class_name Sentry

## Seconds between shots.
@export var reload := 2.6

## The [FrontShield] child node.
var shield: FrontShield


## Finds the [code]FrontShield[/code] child after the base setup.
func setup() -> void:
	super()
	shield = get_node("FrontShield")


## Turns the shield toward the player and shoots along its facing every [member reload] seconds.
func think(dt: float, _speed_up: float) -> void:
	_track_player(dt)
	if count_down(dt, reload):
		Field.shoot(position + shield.facing * 34.0, shield.facing * 290.0)
		Audio.play("shoot", 0.9)


## Turns the shield toward the player by its turn speed over [param dt] seconds and rotates the shield visual.
func _track_player(dt: float) -> void:
	shield.turn_toward(direction_to_player(), shield.turn_speed * dt)
	shield.aim_visual(self)


## Points the shield at the player right away.
func on_spawn() -> void:
	shield.face(direction_to_player())
	shield.aim_visual(self)


## Returns [code]true[/code] if the shield stops an attack coming from [param toward_attacker].
func blocks_attack(toward_attacker: Vector2) -> bool:
	return shield.blocks(toward_attacker)
