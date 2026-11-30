# Boss: chains very fast dashes and can't be hurt. Strike him in the middle of a
# dash to parry it. He staggers, and your next hit takes one health.
extends Dasher

## Dashes in a row before he stops to rest.
@export var chain_length := 3
## Warning before each following dash in a chain.
@export var chain_windup := 0.45
## How long you have to strike after a parry.
@export var stagger_time := 2.5
@export var guard_time := 1.4

var dashes := 0


func think(game, dt: float, _speed_up: float) -> void:
	if mode == "stagger":
		show_line(aim_dir, line_length, 0.0)
		if open_left <= 0.0:
			_recover(rest_time)
	else:
		var before := mode
		dash_step(game, dt, speed)
		if before == "dash" and mode == "rest":
			game.ring_shot(position, 8, aim_dir.angle(), 240.0)
			dashes += 1
			if dashes % chain_length != 0:
				mode = "wind"
				timer = chain_windup
	show_rings(mode == "stagger")


func _recover(time: float) -> void:
	mode = "rest"
	timer = time
	open_left = 0.0
	dashes = 0


func blade_contact(game) -> String:
	if mode != "dash" or guard > 0.0:
		return ""
	mode = "stagger"
	open_left = stagger_time
	game.iframes = maxf(game.iframes, 0.6)
	game.effects.text(position + Vector2(0, -80), "PARRIED! STRIKE NOW", game.GOLD, 32)
	game.effects.ring(position, 90.0, game.GOLD, 0.35)
	game.audio.play("block", 1.6)
	show_rings(true)
	return "counter"


func is_armored(_game) -> bool:
	return mode != "stagger" or guard > 0.0


func is_harmless() -> bool:
	return mode == "stagger" or guard > 0.0


func on_damaged(_game) -> void:
	guard = guard_time
	_recover(guard_time + 0.4)
	show_rings(false)
