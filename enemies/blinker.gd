## Walks at the player and sidesteps the first blade that comes close, then needs [member dodge_recharge] seconds to recharge. It never stops the blade.
extends Chaser

## Distance in pixels from the blade's path that triggers a dodge.
@export var dodge_range := 90.0
## Seconds before it can dodge again (stored in [member Ennemy.charge]).
@export var dodge_recharge := 3.0

## The arena rectangle shrunk by [member Ennemy.radius], so a dodge keeps the enemy fully inside. Set every frame in [method think].
var arena := Rect2()


## Updates [member arena], walks like a [Chaser] and shows the [code]ReadyRing[/code] while the dodge is ready.
func think(dt: float, speed_up: float) -> void:
	arena = Arena.RECT.grow(-radius)
	super(dt, speed_up)
	get_node("ReadyRing").visible = charge <= 0.0


## If the dodge is ready and the blade path from [param from] to [param to] passes within [member dodge_range], jumps 130 pixels sideways away from the path and starts recharging. Always returns [code]null[/code] because the blade is never stopped.
func intercept(from: Vector2, to: Vector2):
	if charge > 0.0 or arena.size == Vector2.ZERO:
		return null
	var closest = blade_passes_within(from, to, dodge_range)
	if closest != null:
		charge = dodge_recharge
		var side := (to - from).normalized().orthogonal()
		if side.dot(position - closest) < 0.0:
			side = -side
		position = (position + side * 130.0).clamp(arena.position, arena.end)
		get_node("ReadyRing").visible = false
	return null
