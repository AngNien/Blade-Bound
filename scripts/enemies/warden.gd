# Boss: a front shield that turns to follow you. Get behind it.
# Each hit makes it untouchable for a moment, and the shield grows wider.
extends Ennemy

@export var ring_interval := 2.6
@export var ring_bullets := 12
@export var bullet_speed := 220.0
@export_group("Shield")
## Half-angle in radians. 1.15 covers about a third of the circle.
@export var shield_start := 1.15
## Added after every hit.
@export var shield_growth := 0.3
@export var shield_max := 2.1
@export var turn_speed := 1.0
@export var turn_growth := 0.12
@export var guard_time := 2.0

var facing := Vector2.DOWN
var hits := 0
var shield_half := 1.15


func on_spawn(game) -> void:
	shield_half = shield_start
	facing = (game.player.position - position).normalized()
	_draw_shield()


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	var wanted: Vector2 = (game.player.position - position).normalized()
	var turn: float = (turn_speed + turn_growth * hits) * dt
	facing = facing.rotated(clampf(facing.angle_to(wanted), -turn, turn))
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = ring_interval
		game.ring_shot(position, ring_bullets, randf() * TAU, bullet_speed)
	var warning: Node2D = get_node("Warning")
	warning.visible = cooldown < 0.6
	warning.scale = Vector2.ONE * (1.0 + maxf(cooldown, 0.0))
	_draw_shield()
	# The gold ring means: the back is open right now.
	show_rings(guard <= 0.0)
	get_node("Shield").visible = guard <= 0.0


func _draw_shield() -> void:
	var _points := PackedVector2Array()
	for i in 33:
		var angle := lerpf(-shield_half, shield_half, i / 32.0)
		_points.append(Vector2.from_angle(angle) * (radius + 22.0))
	var shield: Line2D = get_node("Shield")
	shield.points = _points
	shield.rotation = facing.angle()


func blocks_attack(toward_attacker: Vector2) -> bool:
	return guard <= 0.0 and absf(facing.angle_to(toward_attacker)) < shield_half


func is_armored(_game) -> bool:
	return guard > 0.0


func on_damaged(game) -> void:
	hits += 1
	shield_half = minf(shield_start + shield_growth * hits, shield_max)
	guard = guard_time
	cooldown = ring_interval
	game.ring_shot(position, ring_bullets, randf() * TAU, bullet_speed)
	show_rings(false)
	get_node("Shield").visible = false
