# Drains your focus while you are inside its ring.
extends Chaser

@export var drain_range := 200.0
@export var drain_rate := 0.45


func think(dt: float, speed_up: float) -> void:
	super(dt, speed_up)
	var offset: Vector2 = Field.player.position - position
	var link: Line2D = get_node("Link")
	link.visible = offset.length() < drain_range
	if link.visible:
		link.points = PackedVector2Array([Vector2.ZERO, offset])
		Run.focus = maxf(0.0, Run.focus - drain_rate * dt)
