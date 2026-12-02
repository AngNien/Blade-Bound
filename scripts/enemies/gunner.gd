extends Kiter

@export var bullet_speed := 320.0


func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	var dir := direction_to_player()
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = randf_range(2.2, 3.0)
		Field.shoot(position, dir * bullet_speed)
		Audio.play("shoot", randf_range(0.9, 1.1))
	show_line(dir, 150.0, 0.5 if cooldown < 0.55 else 0.0)
