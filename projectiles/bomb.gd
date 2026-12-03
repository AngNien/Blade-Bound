## A bomb that explodes after a short countdown. It is blue when friendly (thrown by the player) and orange otherwise. The countdown and explosion are handled elsewhere.
extends Node2D

## Seconds until the bomb explodes.
var time_left := 0.5
## Blast radius in pixels.
var radius := 100.0
## [code]true[/code] if the bomb belongs to the player rather than an enemy.
var friendly := false


## Places the bomb at [param at] with a fuse of [param time] seconds and blast radius [param size], and tints it by [param is_friendly].
func setup(at: Vector2, time: float, size: float, is_friendly: bool) -> void:
	position = at
	time_left = time
	radius = size
	friendly = is_friendly
	# The scene is drawn with a radius of 100.
	$Area.scale = Vector2.ONE * (size / 100.0)
	$Area/Outline.width = 200.0 / size
	modulate = Color(0.2, 0.9, 1.0) if is_friendly else Color(1.0, 0.55, 0.15)
