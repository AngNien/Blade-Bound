extends "res://scripts/enemies/enemy.gd"

@export var node_scene: PackedScene
@export var minion_scene: PackedScene
@export var node_count := 3
@export var regrow_time := 7.0
@export var minion_interval := 3.2

var regrow := 7.0
var nodes: Array = []


func on_spawn(game) -> void:
	_grow_nodes(game)


func _grow_nodes(game) -> void:
	nodes.clear()
	for i in node_count:
		var angle := TAU * i / node_count
		var node = game.add_enemy(node_scene, game.inside(position + Vector2.from_angle(angle) * 125.0))
		node.hive = self
		node.orbit_angle = angle
		nodes.append(node)


func think(game, dt: float, _speed_up: float) -> void:
	chase(game, dt, speed)
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = minion_interval
		if game.enemies.size() + game.newborn.size() < 14:
			for side in [-1.0, 1.0]:
				game.add_enemy(minion_scene, game.inside(position + Vector2(side * 70.0, 40.0)))
	# Exposed for a while after the nodes die, then it grows new ones.
	if is_armored(game):
		regrow = regrow_time
	else:
		regrow -= dt
		if regrow <= 0.0:
			regrow = regrow_time
			_grow_nodes(game)
	get_node("GuardRing").visible = is_armored(game)
	get_node("Visual/Core").color = burst_color if is_armored(game) else Color(1.0, 0.85, 0.3)


func is_armored(_game) -> bool:
	for node in nodes:
		if is_instance_valid(node) and not node.dead:
			return true
	return false


func on_death(_game, _attack: int) -> void:
	for node in nodes:
		if is_instance_valid(node):
			node.dead = true
