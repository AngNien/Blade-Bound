## Boss: the Hive Mother. Her core is sealed while any of her orbiting nodes live.
## Break them all, then land one hit before she seals again. She grows an extra node after every hit.
extends Boss

## Scene of the [HiveNode] orbiters she spawns.
@export var node_scene: PackedScene
## Scene of the minions spawned in pairs while her core is sealed.
@export var minion_scene: PackedScene
## Number of nodes at the start, before any hit.
@export var node_count := 3
## Most nodes she can have at once.
@export var max_nodes := 5
## Seconds between minion pairs while the core is sealed.
@export var minion_interval := 3.6
## How long the core stays open once every node is broken.
@export var open_time := 4.0

## The orbiting nodes that currently guard the core.
var nodes := Squad.new()
## Hits taken so far. Each one adds a node and speeds up the orbit.
var hits := 0
## [code]true[/code] while every node is broken and the core is open.
var exposed := false


## Spawns the first ring of nodes.
func on_spawn() -> void:
	_grow_nodes()


## Replaces the node ring with [code]node_count + hits[/code] nodes (up to [member max_nodes]), evenly spaced 125 pixels from her. Orbit speed is 0.9 plus 0.25 per hit.
func _grow_nodes() -> void:
	nodes.forget()
	var count := mini(node_count + hits, max_nodes)
	for i in count:
		var angle := TAU * i / count
		var node = nodes.spawn(node_scene, Arena.inside(position + Vector2.from_angle(angle) * 125.0))
		node.hive = self
		node.orbit_angle = angle
		node.orbit_speed = 0.9 + 0.25 * hits


## Chases the player. While sealed it spawns a minion pair each [member minion_interval] (if fewer than 14 enemies exist) and exposes the core once all nodes are gone. While exposed it re-seals when the opening runs out.
func think(dt: float, _speed_up: float) -> void:
	chase(dt, speed)
	if exposed:
		if open_left <= 0.0:
			_seal()
	else:
		if count_down(dt, minion_interval) and Field.enemies.size() + Field.newborn.size() < 14:
			spawn_pair(minion_scene, 70.0, 40.0)
		if not nodes.any_alive():
			exposed = true
			open_left = open_time
			Field.effects.text(position + Vector2(0, -80), "CORE EXPOSED", Palette.GOLD, 32)
	_show_state()


## Updates the rings and tints the core gold while it is exposed.
func _show_state() -> void:
	show_rings(is_vulnerable())
	get_node("Visual/Core").color = Color(1.0, 0.85, 0.3) if exposed else burst_color


## Closes the core and spawns a fresh ring of nodes.
func _seal() -> void:
	exposed = false
	open_left = 0.0
	_grow_nodes()


## Returns [code]true[/code] while the core is [member exposed].
func is_open() -> bool:
	return exposed


## Counts the hit, starts the guard time and seals the core again with more nodes.
func on_damaged() -> void:
	hits += 1
	guard = guard_time
	_seal()
	_show_state()


## Removes the remaining nodes without rewards.
func on_death(_attack: int) -> void:
	nodes.dismiss()
