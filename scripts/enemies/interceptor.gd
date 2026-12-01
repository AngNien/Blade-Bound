extends Kiter

## Match this to the RangeRing line.
@export var intercept_range := 170.0
@export var recharge := 3.5


func think(game, dt: float, _speed_up: float) -> void:
	hold_distance(game, speed * dt)
	position += direction_to_player(game).orthogonal() * 55.0 * dt
	get_node("RangeRing").visible = charge <= 0.0


func intercept(from: Vector2, to: Vector2):
	if charge > 0.0:
		return null
	var closest = blade_passes_within(from, to, intercept_range)
	if closest == null:
		return null
	charge = recharge
	get_node("RangeRing").visible = false
	return closest
