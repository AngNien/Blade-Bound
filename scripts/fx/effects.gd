# Spawns the small effect scenes in scenes/fx. Open them to change the look.
extends Node2D

const BurstScene = preload("res://scenes/fx/burst.tscn")
const SlashScene = preload("res://scenes/fx/slash.tscn")
const RingScene = preload("res://scenes/fx/ring.tscn")
const TextScene = preload("res://scenes/fx/float_text.tscn")
const MAX_EFFECTS := 160


func clear() -> void:
	for child in get_children():
		child.queue_free()


func _full() -> bool:
	return get_child_count() >= MAX_EFFECTS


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
