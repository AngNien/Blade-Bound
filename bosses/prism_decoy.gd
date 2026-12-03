## An illusion of the Prism.
## It looks the same but never shoots by itself. Striking it bursts it into bullets.
extends Ennemy

## Number of bullets in the ring it fires when struck.
@export var burst_bullets := 8
## Speed of those bullets in pixels per second.
@export var bullet_speed := 170.0

## The real Prism this illusion copies. Set by the Prism when it is made.
var source = null


## Copies the Prism's health and guard ring so nothing gives it away. Marks itself dead if the Prism is gone.
func think(_dt: float, _speed_up: float) -> void:
	if is_gone(source):
		dead = true
		return
	# Copy everything that could give it away.
	hp = source.hp
	get_node("GuardRing").visible = source.guard > 0.0


## Returns [code]true[/code]: only the thrown blade can touch it.
func only_blade() -> bool:
	return true


## When the blade strikes it, the illusion dies in a burst of bullets. Returns [code]"stop"[/code] so no damage is dealt.
func blade_contact() -> String:
	dead = true
	Field.effects.text(position + Vector2(0, -80), "ILLUSION", Color.WHITE, 28)
	Field.effects.burst(position, burst_color, 24, 380.0)
	Field.ring_shot(position, burst_bullets, randf() * TAU, bullet_speed)
	return "stop"
