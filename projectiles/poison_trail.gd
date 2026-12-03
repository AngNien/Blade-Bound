## A short-lived poison line left behind by an enemy. It fades out over its last second.
extends Line2D

## Seconds the trail lasts.
@export var duration := 1.6

## Seconds of life left.
var life := 1.6
## Start point of the trail.
var start := Vector2.ZERO
## End point of the trail.
var finish := Vector2.ZERO


## Sets the trail to run from [param from] to [param to] and resets its life to [member duration].
func setup(from: Vector2, to: Vector2) -> void:
	start = from
	finish = to
	life = duration
	points = PackedVector2Array([from, to])


## Advances the trail by [param dt] seconds and fades it during its last second.
func tick(dt: float) -> void:
	life -= dt
	modulate.a = clampf(life, 0.0, 1.0)
