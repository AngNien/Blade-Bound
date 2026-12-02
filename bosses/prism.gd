# Boss: hides among illusions. Only the real one shoots. Striking an illusion
# bursts it into bullets. Each real hit shuffles everyone.
extends Boss

@export var decoy_scene: PackedScene
@export var shot_interval := 0.34
@export var blink_interval := 6.0
@export var decoy_count := 2
## One more illusion once its health is this low.
@export var extra_decoy_at := 2

var spiral := 0.0
var blink_timer := 1.5
var decoys := Squad.new()


func think(dt: float, _speed_up: float) -> void:
	spiral += 1.1 * dt
	if count_down(dt, shot_interval):
		Field.ring_shot(position, 3, spiral, 200.0)
	blink_timer -= dt
	if blink_timer <= 0.0:
		_shuffle()
	get_node("GuardRing").visible = guard > 0.0


func on_damaged() -> void:
	guard = guard_time
	get_node("GuardRing").visible = true
	_shuffle()


# Moves the real Prism and makes a new set of illusions.
func _shuffle() -> void:
	blink_timer = blink_interval
	# A short pause, so the first shot doesn't give the real one away at once.
	cooldown = 1.2
	_clear_decoys()
	var taken: Array = []
	_teleport(self, taken)
	var count := decoy_count + (1 if hp <= extra_decoy_at else 0)
	for i in count:
		var decoy = decoys.spawn(decoy_scene, position)
		decoy.source = self
		decoy.hp = hp
		# Same spin angle as the real one.
		decoy.get_node("Visual").rotation = get_node("Visual").rotation
		_teleport(decoy, taken)


func _teleport(body, taken: Array) -> void:
	Field.effects.burst(body.position, burst_color, 20, 350.0)
	var box: Rect2 = Arena.RECT.grow(-90.0)
	var spot := box.get_center()
	for attempt in 40:
		spot = Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		var clear: bool = spot.distance_to(Field.player.position) > 300.0
		for other in taken:
			clear = clear and spot.distance_to(other) > 190.0
		if clear:
			break
	taken.append(spot)
	body.position = spot
	body.age = 0.0
	Field.effects.burst(spot, burst_color, 20, 350.0)


func _clear_decoys() -> void:
	for decoy in decoys.living():
		Field.effects.burst(decoy.position, burst_color, 8, 220.0)
	decoys.dismiss()


func on_death(_attack: int) -> void:
	_clear_decoys()
