## An enemy that tries to stay at a comfortable distance from the player. Subclasses call [method hold_distance] and add an attack.
extends Ennemy
class_name Kiter

@export_group("Distance")
## Backs away when the player is closer than this.
@export var nearest := 250.0
## Walks closer when the player is farther than this.
@export var farthest := 380.0


## Walks toward the player if farther than [member farthest] and away if closer than [member nearest]. [param step] is how far it may move this frame; backing away is 30% slower.
func hold_distance(step: float) -> void:
	var offset: Vector2 = Field.player.position - position
	if offset.length() > farthest:
		position += offset.normalized() * step
	elif offset.length() < nearest:
		position -= offset.normalized() * step * 0.7
