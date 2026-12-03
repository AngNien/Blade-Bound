## Boss: the Prism. It hides among illusions and only the real one shoots.
## Striking an illusion bursts it into bullets. Each real hit shuffles everyone.
extends Boss

## Scene of the illusions ([PrismDecoy]).
@export var decoy_scene: PackedScene
## Seconds between the real Prism's shots.
@export var shot_interval := 0.34
## Seconds between automatic shuffles.
@export var blink_interval := 6.0
## Number of illusions after each shuffle.
@export var decoy_count := 2
## One more illusion once its health is this low.
@export var extra_decoy_at := 2

## Angle of the spiral of bullets, in radians. It turns 1.1 radians per second.
var spiral := 0.0
## Seconds until the next automatic shuffle.
var blink_timer := 1.5
## The illusions that currently exist.
var decoys := Squad.new()


## Fires a ring of 3 bullets at 200 pixels per second every [member shot_interval], turning along [member spiral]. Shuffles when [member blink_timer] runs out.
func think(dt: float, _speed_up: float) -> void:
	spiral += 1.1 * dt
	if count_down(dt, shot_interval):
		Field.ring_shot(position, 3, spiral, 200.0)
	blink_timer -= dt
	if blink_timer <= 0.0:
		_shuffle()
	get_node("GuardRing").visible = guard > 0.0


## Starts the guard time and shuffles the Prism and its illusions.
func on_damaged() -> void:
	guard = guard_time
	get_node("GuardRing").visible = true
	_shuffle()


## Moves the real Prism and makes a new set of illusions, and restarts [member blink_timer].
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


## Moves [param body] to a random spot in the arena at least 300 pixels from the player and 190 pixels from every position in [param taken], with a burst effect at both ends. The chosen spot is added to [param taken].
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


## Bursts and removes all current illusions without rewards.
func _clear_decoys() -> void:
	for decoy in decoys.living():
		Field.effects.burst(decoy.position, burst_color, 8, 220.0)
	decoys.dismiss()


## Removes the illusions when the real Prism dies.
func on_death(_attack: int) -> void:
	_clear_decoys()
