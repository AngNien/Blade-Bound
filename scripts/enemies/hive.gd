# Boss: her core is sealed while any node lives. Break them all, then land one
# hit before she seals again. She grows an extra node after every hit.
extends Ennemy

@export var node_scene: PackedScene
@export var minion_scene: PackedScene
@export var node_count := 3
@export var max_nodes := 5
@export var minion_interval := 3.6
## How long the core stays open once every node is broken.
@export var open_time := 4.0
@export var guard_time := 1.0

var nodes: Array = []
var hits := 0
var exposed := false


func on_spawn(game) -> void:
	_grow_nodes(game)


func _grow_nodes(game) -> void:
	nodes.clear()
	var count := mini(node_count + hits, max_nodes)
	for i in count:
		var angle := TAU * i / count
		var node = game.add_enemy(node_scene, game.inside(position + Vector2.from_angle(angle) * 125.0))
		node.hive = self
		node.orbit_angle = angle
		node.orbit_speed = 0.9 + 0.25 * hits
		# The throw that made them can't also break them.
		node.hit_id = game.throw_id
		nodes.append(node)


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	if exposed:
		if open_left <= 0.0:
			_seal(game)
	else:
		cooldown -= dt
		if cooldown <= 0.0:
			cooldown = minion_interval
			if game.enemies.size() + game.newborn.size() < 14:
				for side in [-1.0, 1.0]:
					game.add_enemy(minion_scene, game.inside(position + Vector2(side * 70.0, 40.0)))
		if not _nodes_alive():
			exposed = true
			open_left = open_time
			game.effects.text(position + Vector2(0, -80), "CORE EXPOSED", game.GOLD, 32)
	_show_state()


func _show_state() -> void:
	show_rings(exposed and guard <= 0.0)
	get_node("Visual/Core").color = Color(1.0, 0.85, 0.3) if exposed else burst_color


func _seal(game) -> void:
	exposed = false
	open_left = 0.0
	_grow_nodes(game)


func _nodes_alive() -> bool:
	for node in nodes:
		if is_instance_valid(node) and not node.dead:
			return true
	return false


func is_armored(_game) -> bool:
	return not exposed or guard > 0.0


func on_damaged(game) -> void:
	hits += 1
	guard = guard_time
	_seal(game)
	_show_state()


func on_death(_game, _attack: int) -> void:
	for node in nodes:
		if is_instance_valid(node):
			node.dead = true
