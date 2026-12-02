# A turret behind a turning shield. It uses the FrontShield component.
extends Ennemy
class_name Sentry

@export var reload := 2.6

var shield: FrontShield


func setup() -> void:
	super()
	shield = get_node("FrontShield")


func think(dt: float, _speed_up: float) -> void:
	_track_player(dt)
	if count_down(dt, reload):
		Field.shoot(position + shield.facing * 34.0, shield.facing * 290.0)
		Audio.play("shoot", 0.9)


func _track_player(dt: float) -> void:
	shield.turn_toward(direction_to_player(), shield.turn_speed * dt)
	shield.aim_visual(self)


func on_spawn() -> void:
	shield.face(direction_to_player())
	shield.aim_visual(self)


func blocks_attack(toward_attacker: Vector2) -> bool:
	return shield.blocks(toward_attacker)
