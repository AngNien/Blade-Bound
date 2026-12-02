extends Node2D


func show_aim(path: Array, shock: float, drag_from: Vector2, drag_to: Vector2) -> void:
	show()
	# The drag handle uses screen coordinates.
	$DragStart.position = drag_from
	$DragEnd.position = drag_to
	$DragLine.points = PackedVector2Array([drag_from, drag_to])
	$Trajectory.visible = path.size() >= 2
	$Landing.visible = path.size() >= 2
	if path.size() >= 2:
		$Trajectory.points = PackedVector2Array(path)
		$Landing.position = path[path.size() - 1]
		$Landing/ShockRing.scale = Vector2.ONE * (shock / 100.0)
		$Landing/ShockRing.width = 200.0 / shock
