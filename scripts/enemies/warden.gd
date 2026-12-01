# Boss: a front shield that turns to follow you. Get behind it.
# Each hit makes it untouchable for a moment, and the shield grows wider.
extends Boss

@export var ring_interval := 2.6
@export var ring_bullets := 12
@export var bullet_speed := 220.0
@export_group("Shield")
## Starting half-angle in radians (replaces the FrontShield's half_angle).
## 1.15 covers about a third of the circle.
@export var shield_start := 1.15
## Added after every hit.
@export var shield_growth := 0.3
@export var shield_max := 2.1
## Added to the FrontShield's turn_speed after every hit.
@export var turn_growth := 0.12

var shield: FrontShield
var hits := 0


func setup(game) -> void:
	super(game)
	shield = get_node("FrontShield")


func on_spawn(game) -> void:
	shield.half_angle = shield_start
	shield.face(direction_to_player(game))
	shield.draw_arc_visual(self)


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	shield.turn_toward(direction_to_player(game), (shield.turn_speed + turn_growth * hits) * dt)
	if count_down(dt, ring_interval):
		spray(game, ring_bullets, bullet_speed)
	var warning: Node2D = get_node("Warning")
	warning.visible = cooldown < 0.6
	warning.scale = Vector2.ONE * (1.0 + maxf(cooldown, 0.0))
	shield.draw_arc_visual(self)
	# The gold ring means: the back is open right now.
	show_rings(is_vulnerable())
	get_node("Shield").visible = guard <= 0.0


func blocks_attack(toward_attacker: Vector2) -> bool:
	return guard <= 0.0 and shield.blocks(toward_attacker)


func on_damaged(game) -> void:
	hits += 1
	shield.half_angle = minf(shield_start + shield_growth * hits, shield_max)
	guard = guard_time
	cooldown = ring_interval
	spray(game, ring_bullets, bullet_speed)
	show_rings(false)
	get_node("Shield").visible = false
