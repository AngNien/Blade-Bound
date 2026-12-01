# An enemy that tries to stay at a comfortable distance from the player.
extends Ennemy
class_name Kiter

@export_group("Distance")
## Backs away when the player is closer than this.
@export var nearest := 250.0
## Walks closer when the player is farther than this.
@export var farthest := 380.0


# "step" is how far it may move this frame. Backing away is a bit slower.
func hold_distance(game, step: float) -> void:
	var offset: Vector2 = game.player.position - position
	if offset.length() > farthest:
		position += offset.normalized() * step
	elif offset.length() < nearest:
		position -= offset.normalized() * step * 0.7
