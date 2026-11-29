extends "res://scripts/enemies/enemy.gd"

@export var turn_speed := 0.9
@export var reload := 2.6
## Half-angle of the shield, in radians. Match it to the Shield line.
@export var shield_half_angle := 1.15

var facing := Vector2.ZERO


func think(game, dt: float, _speed_up: float) -> void:
	var dir: Vector2 = (game.player.position - position).normalized()
	if facing == Vector2.ZERO:
		facing = dir
	facing = facing.rotated(clampf(facing.angle_to(dir), -turn_speed * dt, turn_speed * dt))
	get_node("Shield").rotation = facing.angle()
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = reload
		game.shoot(position + facing * 34.0, facing * 290.0)
		game.audio.play("shoot", 0.9)


func on_spawn(game) -> void:
	facing = (game.player.position - position).normalized()
	get_node("Shield").rotation = facing.angle()


func blocks_attack(toward_attacker: Vector2) -> bool:
	return absf(facing.angle_to(toward_attacker)) < shield_half_angle
