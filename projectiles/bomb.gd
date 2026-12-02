extends Node2D

var time_left := 0.5
var radius := 100.0
var friendly := false


func setup(at: Vector2, time: float, size: float, is_friendly: bool) -> void:
	position = at
	time_left = time
	radius = size
	friendly = is_friendly
	# The scene is drawn with a radius of 100.
	$Area.scale = Vector2.ONE * (size / 100.0)
	$Area/Outline.width = 200.0 / size
	modulate = Color(0.2, 0.9, 1.0) if is_friendly else Color(1.0, 0.55, 0.15)
