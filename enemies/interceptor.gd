## Keeps its distance while circling the player. It shoots down the thrown blade when the blade passes within [member intercept_range], then recharges.
extends Kiter

## Match this to the RangeRing line.
@export var intercept_range := 170.0
## Seconds before it can shoot the blade down again (stored in [member Ennemy.charge]).
@export var recharge := 3.5


## Holds its distance, drifts sideways around the player and shows the [code]RangeRing[/code] while the intercept is ready.
func think(dt: float, _speed_up: float) -> void:
	hold_distance(speed * dt)
	position += direction_to_player().orthogonal() * 55.0 * dt
	get_node("RangeRing").visible = charge <= 0.0


## If ready and the blade path from [param from] to [param to] passes within [member intercept_range], starts recharging and returns the closest point where the blade is shot down. Otherwise returns [code]null[/code].
func intercept(from: Vector2, to: Vector2):
	if charge > 0.0:
		return null
	var closest = blade_passes_within(from, to, intercept_range)
	if closest == null:
		return null
	charge = recharge
	get_node("RangeRing").visible = false
	return closest
