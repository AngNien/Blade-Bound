## Shows the aiming guides: the drag line, the predicted blade path and the landing shock ring.
extends Node2D


## Shows the preview. [param path] is the list of predicted blade points (shown only if it has at least two), [param shock] is the landing shock radius, and [param drag_from] and [param drag_to] are the screen positions of the drag. [param show_landing] is [code]false[/code] to hide the landing ring (Blind Aim curse).
func show_aim(path: Array, shock: float, drag_from: Vector2, drag_to: Vector2, show_landing := true) -> void:
	show()
	# The drag handle uses screen coordinates.
	$DragStart.position = drag_from
	$DragEnd.position = drag_to
	$DragLine.points = PackedVector2Array([drag_from, drag_to])
	$Trajectory.visible = path.size() >= 2
	$Landing.visible = path.size() >= 2 and show_landing
	if path.size() >= 2:
		$Trajectory.points = PackedVector2Array(path)
		$Landing.position = path[path.size() - 1]
		$Landing/ShockRing.scale = Vector2.ONE * (shock / 100.0)
		$Landing/ShockRing.width = 200.0 / shock
