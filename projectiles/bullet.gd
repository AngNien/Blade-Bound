## An enemy projectile. Used by both bullets and mines (a mine is a bullet that does not move).
extends Node2D

## Seconds before it disappears.
@export var lifetime := 8.0
## Seconds before it can hurt the player.
## Seconds before it can hurt the player.
@export var arm_time := 0.0
## Rotation speed in radians per second.
@export var spin_speed := 0.0

## Movement in pixels per second.
var velocity := Vector2.ZERO
## Seconds of life left.
var life := 8.0
## Seconds left until it is armed. It is drawn faded while greater than 0.
var arm := 0.0
## Whether it has been marked for removal.
var dead := false


## Starts it at [param from] with [param speed] as its velocity, resets its timers and turns it to face its direction.
func launch(from: Vector2, speed: Vector2) -> void:
	position = from
	velocity = speed
	life = lifetime
	arm = arm_time
	if velocity != Vector2.ZERO:
		rotation = velocity.angle()


## Advances it by [param dt] seconds: moves, spins, counts down arming and life, and fades while unarmed.
func tick(dt: float) -> void:
	position += velocity * dt
	rotation += spin_speed * dt
	arm = maxf(0.0, arm - dt)
	life -= dt
	modulate.a = 0.4 if arm > 0.0 else 1.0
