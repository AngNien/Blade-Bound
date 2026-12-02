# The play area.
class_name Arena

const RECT := Rect2(24, 130, 672, 1120)
const PLAYER_R := 18.0


# Keeps a point where the player can stand.
static func inside(point: Vector2) -> Vector2:
	var box := RECT.grow(-PLAYER_R)
	return point.clamp(box.position, box.end)
