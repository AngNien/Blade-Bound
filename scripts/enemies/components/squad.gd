# Helper object: a group of enemies that another enemy created and watches,
# like the Hive's nodes, the Overlord's guard or the Prism's illusions.
extends RefCounted
class_name Squad

var members: Array = []


# The throw that is in the air right now can't also hit the new member.
func spawn(game, scene: PackedScene, at: Vector2):
	var member = game.add_enemy(scene, at)
	member.hit_id = game.throw_id
	members.append(member)
	return member


func living() -> Array:
	return members.filter(func(member): return not Ennemy.is_gone(member))


func any_alive() -> bool:
	return not living().is_empty()


# Stops watching them. Any still alive stay in the arena.
func forget() -> void:
	members.clear()


# Removes them from the arena without rewards, then forgets them.
func dismiss() -> void:
	for member in members:
		if is_instance_valid(member):
			member.dead = true
	forget()
