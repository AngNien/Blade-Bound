# Walks, winds up (showing a line), dashes in a straight line, rests.
# All of that is the DashAttack component.
extends Ennemy
class_name Dasher

var dash: DashAttack


func setup(game) -> void:
	super(game)
	dash = get_node("DashAttack")


func think(game, dt: float, speed_up: float) -> void:
	dash.step(self, game, dt, speed * speed_up)
