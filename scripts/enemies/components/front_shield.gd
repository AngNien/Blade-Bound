# Component: a shield on one side that slowly turns toward the player.
# It needs a child of the enemy called "Shield" to show where it points.
extends Node
class_name FrontShield

## Half-angle of the shield, in radians. 1.15 covers about a third of the circle.
@export var half_angle := 1.15
## How fast it turns, in radians per second.
@export var turn_speed := 0.9

var facing := Vector2.ZERO


# Snaps straight to a direction.
func face(direction: Vector2) -> void:
	facing = direction


func turn_toward(direction: Vector2, max_turn: float) -> void:
	if facing == Vector2.ZERO:
		facing = direction
	facing = facing.rotated(clampf(facing.angle_to(direction), -max_turn, max_turn))


func blocks(toward_attacker: Vector2) -> bool:
	return absf(facing.angle_to(toward_attacker)) < half_angle


# For a "Shield" whose shape is drawn in the scene: just rotate it.
func aim_visual(body: Node) -> void:
	body.get_node("Shield").rotation = facing.angle()


# For a "Shield" Line2D whose width changes: redraw the arc, then rotate it.
func draw_arc_visual(body: Ennemy) -> void:
	var arc := PackedVector2Array()
	for i in 33:
		var angle := lerpf(-half_angle, half_angle, i / 32.0)
		arc.append(Vector2.from_angle(angle) * (body.radius + 22.0))
	var line: Line2D = body.get_node("Shield")
	line.points = arc
	line.rotation = facing.angle()
