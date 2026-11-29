# Used by both bullets and mines.
extends Node2D

@export var lifetime := 8.0
## Seconds before it can hurt the player.
@export var arm_time := 0.0
@export var spin_speed := 0.0

var velocity := Vector2.ZERO
var life := 8.0
var arm := 0.0
var dead := false


func launch(from: Vector2, speed: Vector2) -> void:
	position = from
	velocity = speed
	life = lifetime
	arm = arm_time
	if velocity != Vector2.ZERO:
		rotation = velocity.angle()


func tick(dt: float) -> void:
	position += velocity * dt
	rotation += spin_speed * dt
	arm = maxf(0.0, arm - dt)
	life -= dt
	modulate.a = 0.4 if arm > 0.0 else 1.0
