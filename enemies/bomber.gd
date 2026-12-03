## Walks at the player and, once close, lights a fuse and explodes. If the player kills it, it still explodes after a delay.
extends Chaser

## Distance in pixels to the player at which the fuse is lit.
@export var trigger_distance := 95.0

## Seconds left on the fuse. Negative while it has not been lit.
var fuse := -1.0


## Walks until the player is within [member trigger_distance], then counts the fuse down and dies in a blast when it runs out. Shows the [code]BlastArea[/code] preview once the fuse is lit.
func think(dt: float, speed_up: float) -> void:
	if fuse < 0.0:
		super(dt, speed_up)
		if position.distance_to(Field.player.position) < trigger_distance:
			fuse = Tuning.bomb_fuse
	else:
		fuse -= dt
		if fuse <= 0.0:
			dead = true
			Field.add_bomb(position, 0.0, Tuning.bomb_radius, false)
	var area: Node2D = get_node("BlastArea")
	area.visible = fuse >= 0.0
	area.scale = Vector2.ONE * (Tuning.bomb_radius / 100.0)


## Drops a delayed bomb where it died, so a kill by the player still explodes.
func on_death(_attack: int) -> void:
	Field.add_bomb(position, Tuning.bomb_fuse, Tuning.bomb_radius, false)
