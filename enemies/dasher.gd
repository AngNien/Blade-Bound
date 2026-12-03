## Walks, winds up (showing a line), dashes in a straight line and rests. All of that is done by the [DashAttack] component.
extends Ennemy
class_name Dasher

## The [DashAttack] child node that runs the attack.
var dash: DashAttack


## Finds the [code]DashAttack[/code] child after the base setup.
func setup() -> void:
	super()
	dash = get_node("DashAttack")


## Lets [member dash] move the enemy at its walking speed.
func think(dt: float, speed_up: float) -> void:
	dash.step(self, dt, speed * speed_up)
