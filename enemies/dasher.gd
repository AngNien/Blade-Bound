# Walks, winds up (showing a line), dashes in a straight line, rests.
# All of that is the DashAttack component.
extends Ennemy
class_name Dasher

var dash: DashAttack


func setup() -> void:
	super()
	dash = get_node("DashAttack")


func think(dt: float, speed_up: float) -> void:
	dash.step(self, dt, speed * speed_up)
