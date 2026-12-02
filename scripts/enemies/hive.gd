# Boss: her core is sealed while any node lives. Break them all, then land one
# hit before she seals again. She grows an extra node after every hit.
extends Boss

@export var node_scene: PackedScene
@export var minion_scene: PackedScene
@export var node_count := 3
@export var max_nodes := 5
@export var minion_interval := 3.6
## How long the core stays open once every node is broken.
@export var open_time := 4.0

var nodes := Squad.new()
var hits := 0
var exposed := false


func on_spawn() -> void:
	_grow_nodes()


func _grow_nodes() -> void:
	nodes.forget()
	var count := mini(node_count + hits, max_nodes)
	for i in count:
		var angle := TAU * i / count
		var node = nodes.spawn(node_scene, Arena.inside(position + Vector2.from_angle(angle) * 125.0))
		node.hive = self
		node.orbit_angle = angle
		node.orbit_speed = 0.9 + 0.25 * hits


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


func _show_state() -> void:
	show_rings(is_vulnerable())
	get_node("Visual/Core").color = Color(1.0, 0.85, 0.3) if exposed else burst_color


func _seal() -> void:
	exposed = false
	open_left = 0.0
	_grow_nodes()


func is_open() -> bool:
	return exposed


func on_damaged() -> void:
	hits += 1
	guard = guard_time
	_seal()
	_show_state()


func on_death(_attack: int) -> void:
	nodes.dismiss()
