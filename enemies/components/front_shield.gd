## Component: a shield on one side that slowly turns toward the player. It needs a child of the enemy called [code]Shield[/code] to show where it points.
extends Node
class_name FrontShield

## Half-angle of the shield, in radians. 1.15 covers about a third of the circle.
@export var half_angle := 1.15
## How fast it turns, in radians per second.
@export var turn_speed := 0.9

## Direction the shield points, as a unit vector. Zero until first set.
var facing := Vector2.ZERO


## Snaps straight to [param direction].
func face(direction: Vector2) -> void:
	facing = direction


## Turns toward [param direction] by at most [param max_turn] radians. If it has no facing yet, it snaps to the direction.
func turn_toward(direction: Vector2, max_turn: float) -> void:
	if facing == Vector2.ZERO:
		facing = direction
	facing = facing.rotated(clampf(facing.angle_to(direction), -max_turn, max_turn))


## Returns [code]true[/code] if an attack coming from [param toward_attacker] is within [member half_angle] of the facing.
func blocks(toward_attacker: Vector2) -> bool:
	return absf(facing.angle_to(toward_attacker)) < half_angle


## For a [code]Shield[/code] whose shape is drawn in the scene: rotates it on [param body] to the facing.
func aim_visual(body: Node) -> void:
	body.get_node("Shield").rotation = facing.angle()


## For a [code]Shield[/code] [Line2D] whose width changes: redraws the arc around [param body] at its radius plus 22 pixels, then rotates it to the facing.
func draw_arc_visual(body: Ennemy) -> void:
	var arc := PackedVector2Array()
	for i in 33:
		var angle := lerpf(-half_angle, half_angle, i / 32.0)
		arc.append(Vector2.from_angle(angle) * (body.radius + 22.0))
	var line: Line2D = body.get_node("Shield")
	line.points = arc
	line.rotation = facing.angle()
