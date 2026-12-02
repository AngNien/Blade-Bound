# Boss: his armor only cracks under his own blasts. Stay close until he fires at
# you, blink away so the blast hits him, then strike while he is cracked.
extends Boss

@export var volley_interval := 2.8
@export var blast_radius := 95.0
## How long the armor stays cracked.
@export var open_time := 3.5

var volleys := 0
var cracked := false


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


func _volley() -> void:
	volleys += 1
	Field.add_bomb(Field.player.position, 1.3, blast_radius, false)
	for i in 3:
		var offset := Vector2.from_angle(randf() * TAU) * randf_range(170.0, 320.0)
		Field.add_bomb(Arena.inside(Field.player.position + offset), 1.5 + 0.2 * i, blast_radius, false)
	if volleys % 3 == 0:
		spray(14, 210.0)


func _show_state() -> void:
	show_rings(cracked)
	get_node("Visual").scale = Vector2.ONE * (0.9 if cracked else 1.0)


func on_enemy_blast() -> void:
	if cracked or guard > 0.0:
		return
	cracked = true
	open_left = open_time
	Field.effects.text(position + Vector2(0, -90), "ARMOR CRACKED", Palette.GOLD, 32)
	Field.effects.ring(position, 120.0, Palette.GOLD, 0.4)
	_show_state()


func is_open() -> bool:
	return cracked


func is_harmless() -> bool:
	return cracked


func on_damaged() -> void:
	cracked = false
	open_left = 0.0
	guard = guard_time
	cooldown = guard_time
	spray(14, 210.0)
	_show_state()
