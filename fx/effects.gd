## Spawns the small visual effects (particle bursts, slashes, rings and floating text) from the scenes in fx/. Open those scenes to change the look.
extends Node2D

## Scene for a particle burst, used by [method burst].
const BurstScene = preload("uid://dr7we7rsdsmio")
## Scene for a fading line, used by [method slash].
const SlashScene = preload("uid://bkqkgfmhskkxu")
## Scene for an expanding ring, used by [method ring].
const RingScene = preload("uid://cndh3npldp1uk")
## Scene for floating text, used by [method text].
const TextScene = preload("uid://16te5qdvpcgu")
## Most effects allowed at once. New bursts, slashes and texts are skipped beyond this.
const MAX_EFFECTS := 160


## Removes all effects.
func clear() -> void:
	for child in get_children():
		child.queue_free()


## Returns [code]true[/code] if the effect limit [constant MAX_EFFECTS] has been reached.
func _full() -> bool:
	return get_child_count() >= MAX_EFFECTS


## Emits a one-shot particle burst at [param at] with [param count] particles of [param color]. [param speed] is the top initial velocity; the lowest is a quarter of it.
func burst(at: Vector2, color: Color, count: int, speed: float) -> void:
	if _full():
		return
	var fx: CPUParticles2D = BurstScene.instantiate()
	fx.position = at
	fx.color = color
	fx.amount = count
	fx.initial_velocity_min = speed * 0.25
	fx.initial_velocity_max = speed
	add_child(fx)
	fx.emitting = true
	var tween := fx.create_tween()
	tween.tween_interval(fx.lifetime + 0.1)
	tween.tween_callback(fx.queue_free)


## Draws a line from [param from] to [param to] of [param color] and [param width] that fades and thins out over [param time] seconds.
func slash(from: Vector2, to: Vector2, color: Color, width: float, time: float) -> void:
	if _full():
		return
	var fx: Line2D = SlashScene.instantiate()
	fx.points = PackedVector2Array([from, to])
	fx.default_color = color
	fx.width = width
	add_child(fx)
	var tween := fx.create_tween()
	tween.tween_property(fx, "modulate:a", 0.0, time)
	tween.parallel().tween_property(fx, "width", 1.0, time)
	tween.tween_callback(fx.queue_free)


## Draws a ring of [param radius] at [param at] that grows and fades over [param time] seconds. Ignores the effect limit.
func ring(at: Vector2, radius: float, color: Color, time: float) -> void:
	var fx: Line2D = RingScene.instantiate()
	fx.position = at
	fx.default_color = color
	fx.scale = Vector2.ONE * (radius / 100.0) * 0.4
	fx.width = 500.0 / radius
	add_child(fx)
	var tween := fx.create_tween()
	tween.tween_property(fx, "scale", Vector2.ONE * (radius / 100.0), time).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(fx, "modulate:a", 0.0, time)
	tween.tween_callback(fx.queue_free)


## Shows floating text [param content] at [param at] with [param color] and font [param size]. It rises and fades, and its x position is clamped to 180 to 540.
func text(at: Vector2, content: String, color: Color, size: int) -> void:
	if _full():
		return
	var fx: Node2D = TextScene.instantiate()
	fx.position = Vector2(clampf(at.x, 180.0, 540.0), at.y)
	var label: Label = fx.get_node("Label")
	label.text = content
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	add_child(fx)
	var tween := fx.create_tween()
	tween.tween_property(fx, "position:y", fx.position.y - 55.0, 0.9)
	tween.parallel().tween_property(fx, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tween.tween_callback(fx.queue_free)
