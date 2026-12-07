## Everything that is on the battlefield: the enemies, bullets, bombs and poison trails, and the ways to add more. Game hands over the nodes in [method setup]. Autoload.
extends Node

## Scene for an enemy bullet.
const BulletScene = preload("uid://dv2c27w70oftb")
## Scene for a mine, a motionless shot.
const MineScene = preload("uid://dkv0qady4j14s")
## Scene for a bomb.
const BombScene = preload("uid://wvmjv4lytqkp")
## Scene for a poison trail.
const TrailScene = preload("uid://72cimrkdx725")

## The enemies in the arena.
var enemies: Array = []
## Enemies created this frame. They join "enemies" at the end of the frame.
var newborn: Array = []
## The enemy shots in the arena, including mines.
var bullets: Array = []
## The bombs that have not exploded yet.
var bombs: Array = []
## The poison trails left by the blade. They are removed when their [code]life[/code] runs out.
var trails: Array = []

## The [code]World[/code] node that holds the playfield and is shaken by screen shake.
var world
## The player node.
var player
## The thrown blade node.
var blade
## The node that draws the aim preview.
var aim_preview
## Node that enemies are added to.
var enemy_layer
## Node that bullets are added to.
var bullet_layer
## Node that bombs are added to.
var bomb_layer
## Node for poison trails.
var trail_layer
## Node that holds the spawn markers.
var spawns
## The visual effects node, which has [code]burst[/code] and [code]clear[/code].
var effects
## The [code]WaveDirector[/code] node that spawns the waves.
var waves
## The [code]MapLayer[/code] node: the arena's map modifier. See [code]arena/map_layer.gd[/code].
var map
## The [code]PerkOverlay[/code] node that draws marks, charge and the time stop tint.
var overlay


## Looks up and stores the playfield nodes from [param main], the game's main node. Called once when the game starts.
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
	map = main.get_node("World/MapLayer")
	overlay = main.get_node("World/PerkOverlay")


## Creates an enemy from [param scene] at position [param at] and returns it. It joins the arena at the end of the current frame.
func add_enemy(scene: PackedScene, at: Vector2):
	var e = scene.instantiate()
	e.position = at
	e.setup()
	newborn.append(e)
	e.on_spawn()
	return e


## Fires an enemy bullet from [param from] with [param velocity].
func shoot(from: Vector2, velocity: Vector2) -> void:
	_add_shot(BulletScene, from, velocity)


## Places a mine at [param at].
func drop_mine(at: Vector2) -> void:
	_add_shot(MineScene, at, Vector2.ZERO)


## Creates a shot from [param scene], launches it and adds it to [member bullets].
func _add_shot(scene: PackedScene, from: Vector2, velocity: Vector2) -> void:
	var shot = scene.instantiate()
	bullet_layer.add_child(shot)
	shot.launch(from, velocity)
	bullets.append(shot)


## Fires [param count] bullets from [param from] evenly around a circle, starting at the angle [param offset] in radians, each at [param speed]. Plays the shoot sound.
func ring_shot(from: Vector2, count: int, offset: float, speed: float) -> void:
	for i in count:
		shoot(from, Vector2.from_angle(offset + TAU * i / count) * speed)
	Audio.play("shoot", 0.7)


## A beam that hurts the player if they stand on it: a segment from [param from] to [param to] where [param width] is how far from the line it reaches on each side. Does nothing while the player is invulnerable.
func beam_hit(from: Vector2, to: Vector2, width: float) -> void:
	var near := Geometry2D.get_closest_point_to_segment(player.position, from, to)
	if Run.iframes <= 0.0 and near.distance_to(player.position) < width + Arena.PLAYER_R * 0.6:
		Combat.hurt()


## Creates a bomb at [param at] that explodes after [param time] seconds with blast [param radius] in pixels. [param friendly] is passed on to the bomb.
func add_bomb(at: Vector2, time: float, radius: float, friendly: bool) -> void:
	var bomb = BombScene.instantiate()
	bomb_layer.add_child(bomb)
	bomb.setup(at, time, radius, friendly)
	bombs.append(bomb)


## Removes every enemy, bullet, bomb, trail and effect, and clears the wave director. Called when a run starts.
func clear_world() -> void:
	for list in [enemies, newborn, bullets, bombs, trails]:
		for item in list:
			item.queue_free()
		list.clear()
	effects.clear()
	waves.clear()


## Removes everything that could still hurt the player (story level won). Enemies burst into effects and bullets are marked dead.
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


## Frees dead enemies and bullets and expired trails, and moves the newborn enemies into the arena. Called every frame.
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


## Returns [code]true[/code] if a boss that is not dead is in the arena or about to join it.
func boss_alive() -> bool:
	for e in enemies + newborn:
		if e.is_boss and not e.dead:
			return true
	return false
