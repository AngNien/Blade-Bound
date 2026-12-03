## Boss: the Siege Titan. His armor only cracks under his own blasts.
## Stay close until he fires at you, blink away so the blast hits him, then strike while he is cracked.
extends Boss

## Seconds between his bomb volleys.
@export var volley_interval := 2.8
## Radius of each bomb's blast, in pixels.
@export var blast_radius := 95.0
## How long the armor stays cracked.
@export var open_time := 3.5

## Number of volleys fired. Every third one also sprays bullets.
var volleys := 0
## [code]true[/code] while his armor is cracked and he can be hurt.
var cracked := false


## While cracked he waits for the opening to end. Otherwise he chases the player and fires a volley every [member volley_interval].
func think(dt: float, _speed_up: float) -> void:
	if cracked:
		if open_left <= 0.0:
			cracked = false
			cooldown = 1.0
	else:
		chase(dt, speed)
		if count_down(dt, volley_interval):
			_volley()
	_show_state()


## Drops one bomb on the player and three more at random spots 170 to 320 pixels around them. Every third volley also fires a ring of 14 bullets.
func _volley() -> void:
	volleys += 1
	Field.add_bomb(Field.player.position, 1.3, blast_radius, false)
	for i in 3:
		var offset := Vector2.from_angle(randf() * TAU) * randf_range(170.0, 320.0)
		Field.add_bomb(Arena.inside(Field.player.position + offset), 1.5 + 0.2 * i, blast_radius, false)
	if volleys % 3 == 0:
		spray(14, 210.0)


## Updates the rings and shrinks him slightly while cracked.
func _show_state() -> void:
	show_rings(cracked)
	get_node("Visual").scale = Vector2.ONE * (0.9 if cracked else 1.0)


## Called when an enemy blast goes off on him. Cracks his armor for [member open_time] seconds unless already cracked or guarding.
func on_enemy_blast() -> void:
	if cracked or guard > 0.0:
		return
	cracked = true
	open_left = open_time
	Field.effects.text(position + Vector2(0, -90), "ARMOR CRACKED", Palette.GOLD, 32)
	Field.effects.ring(position, 120.0, Palette.GOLD, 0.4)
	_show_state()


## Returns [code]true[/code] while the armor is [member cracked].
func is_open() -> bool:
	return cracked


## Returns [code]true[/code] while he is cracked, so touching him is safe.
func is_harmless() -> bool:
	return cracked


## Closes the armor, starts the guard time, delays his next volley by it and fires a ring of 14 bullets.
func on_damaged() -> void:
	cracked = false
	open_left = 0.0
	guard = guard_time
	cooldown = guard_time
	spray(14, 210.0)
	_show_state()
