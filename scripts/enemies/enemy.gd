# Base for every enemy and boss. Stats are edited per scene in the Inspector.
# The hitbox size is the CircleShape2D of the "Hitbox" child.
#
# How enemies are put together:
#   Parent classes say what an enemy is:
#     Ennemy -> Chaser (walks at you), Kiter (keeps its distance), Boss.
#   Components are abilities it has, added as child nodes in its scene
#   (scripts/enemies/components): DashAttack, FrontShield.
#   Squad is a helper object for enemies that look after other enemies.
extends Area2D
class_name Ennemy

@export_group("Stats")
@export var max_hp := 1
@export var speed := 90.0
@export var points := 10
@export var xp_value := 1
@export var gold_value := 1
@export_group("Waves")
@export var first_wave := 1
@export var intro_tip := ""
## At most a few of these appear in one wave.
@export var limited_per_wave := false
@export var spawns_on_edge := true
@export_group("Behaviour")
@export var is_boss := false
@export var display_name := ""
## Shown on the boss warning.
@export_multiline var boss_description := ""
@export var solid := true
@export var pushable := true
@export var poisonable := true
@export_group("Look")
@export var burst_color := Color(1.0, 0.2, 0.55)
@export var face_player := true
@export var spin_speed := 0.0

var radius := 20.0
var hp := 1
var hit_id := -1
var dead := false
var stun := 0.0
var slow_time := 0.0
var cooldown := 2.0
var charge := 0.0
var age := 0.0
## Seconds until a Deep Cut wound takes 1 more health. 0 means no wound.
var deep_cut := 0.0


# Called right after instantiating, before the node enters the tree.
func setup(_game) -> void:
	var hitbox: CollisionShape2D = get_node("Hitbox")
	var circle: CircleShape2D = hitbox.shape
	radius = circle.radius
	hp = max_hp
	cooldown = randf_range(1.4, 2.4)


func tick(game, dt: float, speed_up: float) -> void:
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
		think(game, own_dt * think_rate(), speed_up)
	_update_look(game, own_dt)


func _update_look(game, dt: float) -> void:
	var visual: Node2D = get_node("Visual")
	if face_player:
		visual.rotation = (game.player.position - position).angle()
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


# Extra countdowns that keep running while stunned.
func _tick_timers(_dt: float) -> void:
	pass


# ---- override these in each enemy script ----

## How fast this enemy's own clock runs.
func think_rate() -> float:
	return 1.0

func think(_game, _dt: float, _speed_up: float) -> void:
	pass


func on_spawn(_game) -> void:
	pass


func on_damaged(_game) -> void:
	pass


func on_death(_game, _attack: int) -> void:
	pass


func is_armored(_game) -> bool:
	return false


# True if a front shield stops an attack coming from this direction.
func blocks_attack(_toward_attacker: Vector2) -> bool:
	return false


# Returns the point where the blade gets shot down, or null.
func intercept(_from: Vector2, _to: Vector2):
	return null


# ---- special hit rules ----

# True for things that only your thrown blade and its landing can hurt.
# Bombs, poison, lightning and orbiting daggers pass them by.
func only_blade() -> bool:
	return is_boss


# Called when your blade touches an "only_blade" target, before any damage.
# "counter": the hit did something useful instead of damage.
# "stop": nothing more should happen. "": carry on as a normal hit.
func blade_contact(_game) -> String:
	return ""


# One of the enemy blasts went off on top of this boss.
func on_enemy_blast(_game) -> void:
	pass


# True while touching this enemy is safe.
func is_harmless() -> bool:
	return false


# ---- shared movement ----

func direction_to_player(game) -> Vector2:
	return (game.player.position - position).normalized()


func chase(game, dt: float, amount: float) -> void:
	position += direction_to_player(game) * amount * dt


# ---- shared attacks ----

# Counts the attack cooldown down. When it runs out it restarts at "interval"
# and this returns true: attack now.
func count_down(dt: float, interval: float) -> bool:
	cooldown -= dt
	if cooldown > 0.0:
		return false
	cooldown = interval
	return true


# A ring of bullets turned to a random angle.
func spray(game, count: int, bullet_speed_used: float) -> void:
	game.ring_shot(position, count, randf() * TAU, bullet_speed_used)


# Telegraph line from this enemy, in a direction.
func show_line(direction: Vector2, length: float, alpha: float) -> void:
	var line: Line2D = get_node("AimLine")
	line.visible = alpha > 0.0
	line.points = PackedVector2Array([Vector2.ZERO, direction * length])
	line.modulate.a = alpha


# ---- shared helpers ----

# One new enemy on each side of this one.
func spawn_pair(game, scene: PackedScene, side_offset: float, drop := 0.0) -> Array:
	var pair: Array = []
	for side in [-1.0, 1.0]:
		pair.append(game.add_enemy(scene, game.inside(position + Vector2(side * side_offset, drop))))
	return pair


# Where the flying blade passes closest to this enemy, if that is nearer than
# "reach". Otherwise null.
func blade_passes_within(from: Vector2, to: Vector2, reach: float):
	var closest := Geometry2D.get_closest_point_to_segment(position, from, to)
	if closest.distance_to(position) < reach:
		return closest
	return null


# ---- buffs ----

func can_be_buffed() -> bool:
	return not is_boss and hp <= max_hp and has_node("BuffRing") and not get_node("BuffRing").visible


# One extra health, shown by the BuffRing.
func buff() -> void:
	hp = max_hp + 1
	get_node("BuffRing").visible = true


# True if another enemy is dead or already freed.
static func is_gone(other) -> bool:
	return not is_instance_valid(other) or other.dead
