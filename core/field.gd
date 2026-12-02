# Everything that is on the battlefield: the enemies, bullets, bombs and poison
# trails, and the ways to add more. Game hands over the nodes in setup().
extends Node

const BulletScene = preload("uid://dv2c27w70oftb")
const MineScene = preload("uid://dkv0qady4j14s")
const BombScene = preload("uid://wvmjv4lytqkp")
const TrailScene = preload("uid://72cimrkdx725")

var enemies: Array = []
## Enemies created this frame. They join "enemies" at the end of the frame.
var newborn: Array = []
var bullets: Array = []
var bombs: Array = []
var trails: Array = []

var world
var player
var blade
var aim_preview
var enemy_layer
var bullet_layer
var bomb_layer
var trail_layer
var spawns
var effects
var waves


func setup(main: Node) -> void:
	world = main.get_node("World")
	player = main.get_node("World/Player")
	blade = main.get_node("World/Blade")
	aim_preview = main.get_node("World/AimPreview")
	enemy_layer = main.get_node("World/Enemies")
	bullet_layer = main.get_node("World/Bullets")
	bomb_layer = main.get_node("World/Bombs")
	trail_layer = main.get_node("World/Trails")
	spawns = main.get_node("World/Spawns")
	effects = main.get_node("World/Effects")
	waves = main.get_node("WaveDirector")


# Creates an enemy that joins the arena at the end of the current frame.
func add_enemy(scene: PackedScene, at: Vector2):
	var e = scene.instantiate()
	e.position = at
	e.setup()
	newborn.append(e)
	e.on_spawn()
	return e


func shoot(from: Vector2, velocity: Vector2) -> void:
	_add_shot(BulletScene, from, velocity)


func drop_mine(at: Vector2) -> void:
	_add_shot(MineScene, at, Vector2.ZERO)


func _add_shot(scene: PackedScene, from: Vector2, velocity: Vector2) -> void:
	var shot = scene.instantiate()
	bullet_layer.add_child(shot)
	shot.launch(from, velocity)
	bullets.append(shot)


func ring_shot(from: Vector2, count: int, offset: float, speed: float) -> void:
	for i in count:
		shoot(from, Vector2.from_angle(offset + TAU * i / count) * speed)
	Audio.play("shoot", 0.7)


# A beam that hurts the player if they stand on it.
func beam_hit(from: Vector2, to: Vector2, width: float) -> void:
	var near := Geometry2D.get_closest_point_to_segment(player.position, from, to)
	if Run.iframes <= 0.0 and near.distance_to(player.position) < width + Arena.PLAYER_R * 0.6:
		Combat.hurt()


func add_bomb(at: Vector2, time: float, radius: float, friendly: bool) -> void:
	var bomb = BombScene.instantiate()
	bomb_layer.add_child(bomb)
	bomb.setup(at, time, radius, friendly)
	bombs.append(bomb)


func clear_world() -> void:
	for list in [enemies, newborn, bullets, bombs, trails]:
		for item in list:
			item.queue_free()
		list.clear()
	effects.clear()
	waves.clear()


# Removes everything that could still hurt the player (story level won).
func clear_threats() -> void:
	for e in enemies + newborn:
		if not e.dead:
			effects.burst(e.position, e.burst_color, 10, 300.0)
		e.dead = true
	for e in newborn:
		e.queue_free()
	newborn.clear()
	for shot in bullets:
		shot.dead = true
	for bomb in bombs:
		bomb.queue_free()
	bombs.clear()


func cleanup() -> void:
	for list in [enemies, bullets]:
		for i in range(list.size() - 1, -1, -1):
			if list[i].dead:
				list[i].queue_free()
				list.remove_at(i)
	for i in range(trails.size() - 1, -1, -1):
		if trails[i].life <= 0.0:
			trails[i].queue_free()
			trails.remove_at(i)
	for e in newborn:
		enemy_layer.add_child(e)
		enemies.append(e)
	newborn.clear()


func boss_alive() -> bool:
	for e in enemies + newborn:
		if e.is_boss and not e.dead:
			return true
	return false
