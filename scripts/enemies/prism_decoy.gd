# An illusion of the Prism. It looks the same but never shoots by itself.
extends Ennemy

@export var burst_bullets := 8
@export var bullet_speed := 170.0

var source = null


func think(_game, _dt: float, _speed_up: float) -> void:
	if not is_instance_valid(source) or source.dead:
		dead = true
		return
	# Copy everything that could give it away.
	hp = source.hp
	get_node("GuardRing").visible = source.guard > 0.0


func only_blade() -> bool:
	return true


func blade_contact(game) -> String:
	dead = true
	game.effects.text(position + Vector2(0, -80), "ILLUSION", Color.WHITE, 28)
	game.effects.burst(position, burst_color, 24, 380.0)
	game.ring_shot(position, burst_bullets, randf() * TAU, bullet_speed)
	return "stop"
