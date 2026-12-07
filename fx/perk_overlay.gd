## Draws what some perks show on the field: the Hunter's Mark crosshair, the Static Charge ring around the player and the blue tint of a time stop. Game calls [method refresh] every frame.
extends Node2D

## Colour of the Hunter's Mark crosshair.
@export var mark_color := Color(1.0, 0.82, 0.3)
## Colour of the Static Charge ring.
@export var static_color := Color(0.4, 0.85, 1.0)
## Colour laid over the arena while time is stopped.
@export var time_stop_tint := Color(0.3, 0.6, 1.0, 0.1)


## Redraws the overlay for this frame.
func refresh() -> void:
	queue_redraw()


## Draws the time stop tint, the mark crosshair and the static ring, each only when it applies.
func _draw() -> void:
	if not Run.state in ["play", "perk", "pause", "fuse", "lab"]:
		return
	if Run.time_stop > 0.0:
		draw_rect(Arena.RECT, time_stop_tint)
	var target = Run.mark_target
	if target != null and is_instance_valid(target) and not target.dead:
		var at: Vector2 = target.position
		var size: float = target.radius + 14.0 + 4.0 * sin(Run.clock * 8.0)
		draw_arc(at, size, 0.0, TAU, 32, mark_color, 3.0, true)
		for i in 4:
			var dir := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
			draw_line(at + dir * (size - 6.0), at + dir * (size + 12.0), mark_color, 3.0, true)
	if Run.perk("static") > 0 and Field.player.visible:
		var at: Vector2 = Field.player.position
		var full: bool = Run.static_charge >= 1.0
		var color: Color = static_color if full else Color(static_color, 0.55)
		draw_arc(at, 46.0, -PI / 2.0, -PI / 2.0 + TAU * Run.static_charge, 40, color, 3.0 if full else 2.0, true)
