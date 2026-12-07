## Base class for every enemy and boss. Stats are edited per scene in the Inspector, and the hitbox size is the [CircleShape2D] of the [code]Hitbox[/code] child.
## Parent classes say what an enemy is: [Chaser] walks at you, [Kiter] keeps its distance and [Boss] is a boss. Components are abilities added as child nodes in the scene ([DashAttack], [FrontShield]). [Squad] is a helper object for enemies that look after other enemies.
extends Area2D
class_name Ennemy

@export_group("Stats")
## Health at spawn. [member hp] is set to this in [method setup].
@export var max_hp := 1
## Base movement speed in pixels per second. Each enemy script decides how it uses it.
@export var speed := 90.0
## Score awarded for the kill, before the combo multiplier.
@export var points := 10
## Experience given to the player on the kill.
@export var xp_value := 1
## Gold given on the kill.
@export var gold_value := 1
@export_group("Waves")
## The first wave in which the wave director may spawn this enemy.
@export var first_wave := 1
## Tip text shown when this enemy is introduced (the wave banner, a story level or a boss warning).
@export var intro_tip := ""
## At most a few of these appear in one wave.
@export var limited_per_wave := false
## [code]true[/code] to spawn on the border of the arena, [code]false[/code] to spawn anywhere inside it.
@export var spawns_on_edge := true
@export_group("Behaviour")
## [code]true[/code] for bosses. Bosses only take damage from the thrown blade (see [method only_blade]).
@export var is_boss := false
## Name shown on the boss warning and in the "DOWN" text when a boss dies.
@export var display_name := ""
## Shown on the boss warning.
@export_multiline var boss_description := ""
## [code]true[/code] if this enemy takes part in the push-apart collision with other enemies.
@export var solid := true
## [code]true[/code] if collisions with other enemies and the Gravity blade's pull can move it.
@export var pushable := true
## [code]true[/code] if the orbiting daggers can kill it when it has 1 health.
@export var poisonable := true
@export_group("Look")
## Color of its death burst and, for bosses, of the boss warning.
@export var burst_color := Color(1.0, 0.2, 0.55)
## [code]true[/code] to turn the [code]Visual[/code] child toward the player. Otherwise it spins at [member spin_speed].
@export var face_player := true
## Rotation of the [code]Visual[/code] child in radians per second. Only used when [member face_player] is [code]false[/code].
@export var spin_speed := 0.0

## Hitbox radius in pixels, read from the [code]Hitbox[/code] shape in [method setup].
var radius := 20.0
## Current health. The enemy dies when a hit brings it to 0.
var hp := 1
## Id of the last attack that hit it, so one throw or blast can't hit it twice. A spawned enemy can be given the current id to be immune to it.
var hit_id := -1
## [code]true[/code] once it is dead or being removed. Other code treats it as gone.
var dead := false
## Seconds of stun left. While stunned it doesn't think and is drawn bright white.
var stun := 0.0
## Seconds of slow left. While slowed its own clock runs at half speed and the frost ring is shown.
var slow_time := 0.0
## [code]true[/code] once this foe survived a hit, so its death counts as killing a tough foe for perks.
var was_tough := false
## Seconds until its next attack. Used by [method count_down] and by several enemy scripts.
var cooldown := 2.0
## Seconds left until an ability recharges, such as the dodge of the Blinker or the shot-down of the Interceptor. It counts down every frame.
var charge := 0.0
## Seconds since it was added, counted in game time.
var age := 0.0


## Called right after instantiating, before the node enters the tree. Reads [member radius] from the hitbox, fills [member hp] and gives [member cooldown] a random first value.
func setup() -> void:
	var hitbox: CollisionShape2D = get_node("Hitbox")
	var circle: CircleShape2D = hitbox.shape
	radius = circle.radius
	hp = max_hp
	cooldown = randf_range(1.4, 2.4)


## Advances the enemy by [param dt] seconds of game time. Counts the stun and slow timers, calls [method think] unless stunned, then updates the look. [param speed_up] is the wave speed multiplier passed on to [method think].
func tick(dt: float, speed_up: float) -> void:
	age += dt
	charge = maxf(0.0, charge - dt)
	var own_dt := dt
	if slow_time > 0.0:
		slow_time -= dt
		own_dt = dt * 0.5
	_tick_timers(own_dt)
	if stun > 0.0:
		stun -= dt
	else:
		think(own_dt * think_rate(), speed_up)
	_update_look(own_dt)


## Turns or spins the [code]Visual[/code] child, flashes it white while stunned and shows or hides the frost, armor and buff rings and the HP label when the scene has them.
func _update_look(dt: float) -> void:
	var visual: Node2D = get_node("Visual")
	if face_player:
		visual.rotation = (Field.player.position - position).angle()
	else:
		visual.rotation += spin_speed * dt
	visual.modulate = Color(3, 3, 3) if stun > 0.0 else Color.WHITE
	get_node("FrostRing").visible = slow_time > 0.0
	if has_node("Visual/Armor"):
		get_node("Visual/Armor").visible = hp > 1
	if has_node("BuffRing"):
		get_node("BuffRing").visible = hp > max_hp
	if has_node("HpLabel"):
		get_node("HpLabel").text = "HP %d" % hp


## Extra countdowns that keep running while stunned. Does nothing here; [Boss] overrides it.
func _tick_timers(_dt: float) -> void:
	pass


# ---- override these in each enemy script ----

## How fast this enemy's own clock runs.
func think_rate() -> float:
	return 1.0

## The behaviour of the enemy, called every frame by [method tick] while not stunned. [param _dt] is its own time delta and [param _speed_up] the wave speed multiplier. Each enemy script overrides it.
func think(_dt: float, _speed_up: float) -> void:
	pass


## Called when the enemy has been added to the arena. Does nothing by default.
func on_spawn() -> void:
	pass


## Called when a hit took health but did not kill it. Does nothing by default.
func on_damaged() -> void:
	pass


## Called when the enemy dies. [param _attack] is the id of the attack that killed it. Does nothing by default.
func on_death(_attack: int) -> void:
	pass


## Returns [code]true[/code] while hits do no damage. Never by default.
func is_armored() -> bool:
	return false


## Returns [code]true[/code] if a front shield stops an attack coming from the direction [param _toward_attacker]. Never by default.
func blocks_attack(_toward_attacker: Vector2) -> bool:
	return false


## Called with the path of the flying blade from [param _from] to [param _to]. Returns the point where the blade gets shot down, or [code]null[/code] to let it pass.
func intercept(_from: Vector2, _to: Vector2):
	return null


# ---- special hit rules ----

## Returns [code]true[/code] for things that only your thrown blade and its landing can hurt. Bombs, poison, lightning and orbiting daggers pass them by. Bosses do.
func only_blade() -> bool:
	return is_boss


## Called when your blade touches an [method only_blade] target, before any damage. Returns [code]"counter"[/code] if the hit did something useful instead of damage, [code]"stop"[/code] if nothing more should happen, or an empty string to carry on as a normal hit.
func blade_contact() -> String:
	return ""


## Called when one of the enemy blasts went off on top of this boss. Does nothing by default.
func on_enemy_blast() -> void:
	pass


## Returns [code]true[/code] while touching this enemy is safe for the player. Never by default.
func is_harmless() -> bool:
	return false


# ---- shared movement ----

## Returns the unit vector from this enemy toward the player.
func direction_to_player() -> Vector2:
	return (Field.player.position - position).normalized()


## Moves toward the player by [param amount] pixels per second over [param dt] seconds.
func chase(dt: float, amount: float) -> void:
	position += direction_to_player() * amount * dt


# ---- shared attacks ----

## Counts [member cooldown] down by [param dt]. When it runs out it restarts at [param interval] and this returns [code]true[/code]: attack now.
func count_down(dt: float, interval: float) -> bool:
	cooldown -= dt
	if cooldown > 0.0:
		return false
	cooldown = interval
	return true


## Fires a ring of [param count] bullets of speed [param bullet_speed_used], turned to a random angle.
func spray(count: int, bullet_speed_used: float) -> void:
	Field.ring_shot(position, count, randf() * TAU, bullet_speed_used)


## Shows the telegraph line (the [code]AimLine[/code] child) from this enemy in [param direction], [param length] pixels long. It is hidden when [param alpha] is 0.
func show_line(direction: Vector2, length: float, alpha: float) -> void:
	var line: Line2D = get_node("AimLine")
	line.visible = alpha > 0.0
	line.points = PackedVector2Array([Vector2.ZERO, direction * length])
	line.modulate.a = alpha


# ---- shared helpers ----

## Adds one new enemy of [param scene] on each side of this one, [param side_offset] pixels away and [param drop] pixels down, kept inside the arena. Returns the two new enemies.
func spawn_pair(scene: PackedScene, side_offset: float, drop := 0.0) -> Array:
	var pair: Array = []
	for side in [-1.0, 1.0]:
		pair.append(Field.add_enemy(scene, Arena.inside(position + Vector2(side * side_offset, drop))))
	return pair


## Returns the point on the blade path from [param from] to [param to] that is closest to this enemy, if it is nearer than [param reach]. Otherwise returns [code]null[/code].
func blade_passes_within(from: Vector2, to: Vector2, reach: float):
	var closest := Geometry2D.get_closest_point_to_segment(position, from, to)
	if closest.distance_to(position) < reach:
		return closest
	return null


# ---- buffs ----

## Returns [code]true[/code] if a Mender can buff it: not a boss, not already buffed, and the scene has a hidden [code]BuffRing[/code].
func can_be_buffed() -> bool:
	return not is_boss and hp <= max_hp and has_node("BuffRing") and not get_node("BuffRing").visible


## Gives one extra health above [member max_hp] and shows the [code]BuffRing[/code].
func buff() -> void:
	hp = max_hp + 1
	get_node("BuffRing").visible = true


## Returns [code]true[/code] if [param other] is already freed or dead.
static func is_gone(other) -> bool:
	return not is_instance_valid(other) or other.dead
