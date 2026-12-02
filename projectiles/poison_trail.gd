extends Line2D

@export var duration := 1.6

var life := 1.6
var start := Vector2.ZERO
var finish := Vector2.ZERO


func setup(from: Vector2, to: Vector2) -> void:
	start = from
	finish = to
	life = duration
	points = PackedVector2Array([from, to])


func tick(dt: float) -> void:
	life -= dt
	modulate.a = clampf(life, 0.0, 1.0)
