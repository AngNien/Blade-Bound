extends Chaser

@export var trigger_distance := 95.0

var fuse := -1.0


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


# Killed by the player: it still explodes, after a delay.
func on_death(_attack: int) -> void:
	Field.add_bomb(position, Tuning.bomb_fuse, Tuning.bomb_radius, false)
