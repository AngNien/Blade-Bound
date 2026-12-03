## Keeps its distance and lobs a delayed blast onto the player's position.
extends Kiter

## Seconds between shots.
@export var reload := 3.6
## Radius of the blast in pixels.
@export var blast_radius := 85.0
## Seconds between the shot and the blast.
@export var fuse := 1.2


## Holds its distance and drops a hostile bomb on the player every [member reload] seconds.
func think(dt: float, speed_up: float) -> void:
	hold_distance(speed * speed_up * dt)
	if count_down(dt, reload):
		Field.add_bomb(Field.player.position, fuse, blast_radius, false)
		Audio.play("shoot", 0.5)
