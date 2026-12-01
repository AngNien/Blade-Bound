# Sidesteps the first blade that comes close, then needs to recharge.
extends Chaser

@export var dodge_range := 90.0
@export var dodge_recharge := 3.0

var arena := Rect2()


func think(game, dt: float, speed_up: float) -> void:
	arena = game.ARENA.grow(-radius)
	super(game, dt, speed_up)
	get_node("ReadyRing").visible = charge <= 0.0


# Never stops the blade; it just moves out of the way.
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
