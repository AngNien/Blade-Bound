# Base for every enemy and boss. Stats are edited per scene in the Inspector.
# The hitbox size is the CircleShape2D of the "Hitbox" child.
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
## Bosses on a second cycle act faster (movement, timers and attacks).
var rage := 1.0
## Bosses: seconds they can't be hurt after taking a hit.
var guard := 0.0
## Bosses: seconds left in the current opening.
var open_left := 0.0
## Seconds until a Deep Cut wound takes 1 more health. 0 means no wound.
var deep_cut := 0.0


# Called right after instantiating, before the node enters the tree.
func setup(_game) -> void:
	var hitbox: CollisionShape2D = get_node("Hitbox")
	var circle: CircleShape2D = hitbox.shape
	radius = circle.radius
	hp = max_hp
	cooldown = randf_range(1.4, 2.4)


func scale_boss(wave: int, cycle: int) -> void:
	hp = roundi(max_hp * (1.0 + 0.6 * cycle))
	rage = 1.0 + 0.2 * mini(cycle, 4)
	points = 300 + 20 * wave
	xp_value = 12 + wave
	gold_value = 30 + 4 * wave


func tick(game, dt: float, speed_up: float) -> void:
	age += dt
	charge = maxf(0.0, charge - dt)
	var own_dt := dt
	if slow_time > 0.0:
		slow_time -= dt
		own_dt = dt * 0.5
	# Not affected by rage, so later cycles don't shorten your openings.
	guard = maxf(0.0, guard - own_dt)
	open_left = maxf(0.0, open_left - own_dt)
	if stun > 0.0:
		stun -= dt
	else:
		think(game, own_dt * rage, speed_up)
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


# ---- override these in each enemy script ----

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


# ---- boss rules ----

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


# White ring: guarded. Gold ring: open.
func show_rings(open: bool) -> void:
	get_node("GuardRing").visible = not open
	get_node("OpenRing").visible = open


# ---- shared movement ----

func chase(game, dt: float, amount: float) -> void:
	position += (game.player.position - position).normalized() * amount * dt


func keep_distance(game, nearest: float, farthest: float, step: float) -> void:
	var offset: Vector2 = game.player.position - position
	if offset.length() > farthest:
		position += offset.normalized() * step
	elif offset.length() < nearest:
		position -= offset.normalized() * step * 0.7


# Telegraph line from this enemy, in a direction.
func show_line(direction: Vector2, length: float, alpha: float) -> void:
	var line: Line2D = get_node("AimLine")
	line.visible = alpha > 0.0
	line.points = PackedVector2Array([Vector2.ZERO, direction * length])
	line.modulate.a = alpha
