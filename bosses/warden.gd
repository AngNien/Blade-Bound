## Boss: the Warden. A front shield turns to follow you, so get behind it.
## Each hit makes him untouchable for a moment, and the shield grows wider.
extends Boss

## Seconds between his rings of bullets.
@export var ring_interval := 2.6
## Bullets in each ring.
@export var ring_bullets := 12
## Speed of those bullets in pixels per second.
@export var bullet_speed := 220.0
@export_group("Shield")
## Starting half-angle in radians (replaces the FrontShield's half_angle).
## 1.15 covers about a third of the circle.
@export var shield_start := 1.15
## Added after every hit.
@export var shield_growth := 0.3
## Largest half-angle the shield can reach, in radians.
@export var shield_max := 2.1
## Added to the FrontShield's turn_speed after every hit.
@export var turn_growth := 0.12

## The [FrontShield] component that blocks hits from the front. Found in [method setup].
var shield: FrontShield
## Hits taken so far. Each one widens and speeds up the shield.
var hits := 0


## Finds the [FrontShield] child node.
func setup() -> void:
	super()
	shield = get_node("FrontShield")


## Sets the starting shield width and turns it toward the player.
func on_spawn() -> void:
	shield.half_angle = shield_start
	shield.face(direction_to_player())
	shield.draw_arc_visual(self)


## Chases the player, turns the shield toward them and fires a ring of bullets every [member ring_interval]. Shows a warning just before the ring and updates the shield and ring visuals.
func think(dt: float, _speed_up: float) -> void:
	chase(dt, speed)
	shield.turn_toward(direction_to_player(), (shield.turn_speed + turn_growth * hits) * dt)
	if count_down(dt, ring_interval):
		spray(ring_bullets, bullet_speed)
	var warning: Node2D = get_node("Warning")
	warning.visible = cooldown < 0.6
	warning.scale = Vector2.ONE * (1.0 + maxf(cooldown, 0.0))
	shield.draw_arc_visual(self)
	# The gold ring means: the back is open right now.
	show_rings(is_vulnerable())
	get_node("Shield").visible = guard <= 0.0


## Returns [code]true[/code] if the shield stops an attack coming from [param toward_attacker]. Not while guarding.
func blocks_attack(toward_attacker: Vector2) -> bool:
	return guard <= 0.0 and shield.blocks(toward_attacker)


## Counts the hit, widens the shield (up to [member shield_max]), starts the guard time and fires an immediate ring of bullets.
func on_damaged() -> void:
	hits += 1
	shield.half_angle = minf(shield_start + shield_growth * hits, shield_max)
	guard = guard_time
	cooldown = ring_interval
	spray(ring_bullets, bullet_speed)
	show_rings(false)
	get_node("Shield").visible = false
