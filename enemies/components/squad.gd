## Helper object: a group of enemies that another enemy created and watches, like the Hive's nodes, the Overlord's guard or the Prism's illusions.
extends RefCounted
class_name Squad

## Every enemy spawned through this squad, alive or not.
var members: Array = []


## Adds an enemy of [param scene] at [param at] and remembers it. The new enemy is immune to the throw in the air right now. Returns it.
func spawn(scene: PackedScene, at: Vector2):
	var member = Field.add_enemy(scene, at)
	member.hit_id = Run.throw_id
	members.append(member)
	return member


## Returns the members that are not dead or freed.
func living() -> Array:
	return members.filter(func(member): return not Ennemy.is_gone(member))


## Returns [code]true[/code] if at least one member is alive.
func any_alive() -> bool:
	return not living().is_empty()


## Stops watching the members. Any still alive stay in the arena.
func forget() -> void:
	members.clear()


## Removes the members from the arena without rewards, then forgets them.
func dismiss() -> void:
	for member in members:
		if is_instance_valid(member):
			member.dead = true
	forget()
