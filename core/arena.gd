## The play area: its rectangle and where the player may stand. Everything here is static, so it is used as [code]Arena.RECT[/code] without an instance.
class_name Arena

## The play area in screen pixels: top-left corner at (24, 130), size 672 by 1120.
const RECT := Rect2(24, 130, 672, 1120)
## The player's collision radius in pixels. Also used to keep the player away from the edge of [constant RECT].
const PLAYER_R := 18.0


## Returns [param point] moved, if needed, to the nearest spot in [constant RECT] shrunk by [constant PLAYER_R], so the player stays fully inside the arena.
static func inside(point: Vector2) -> Vector2:
	var box := RECT.grow(-PLAYER_R)
	return point.clamp(box.position, box.end)
