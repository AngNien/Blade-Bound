## Walks at the player and drains focus while the player is inside its ring.
extends Chaser

## Distance in pixels within which it drains focus.
@export var drain_range := 200.0
## Focus drained per second of [member Run.focus].
@export var drain_rate := 0.45


## Chases and, when the player is within [member drain_range], shows the [code]Link[/code] line and lowers the player's focus.
func think(dt: float, speed_up: float) -> void:
	super(dt, speed_up)
	var offset: Vector2 = Field.player.position - position
	var link: Line2D = get_node("Link")
	link.visible = offset.length() < drain_range
	if link.visible:
		link.points = PackedVector2Array([Vector2.ZERO, offset])
		Run.focus = maxf(0.0, Run.focus - drain_rate * dt)
