class_name BoardGeometry
extends RefCounted
## Converts between squares and board-local pixels for any board angle.

const TILE := 42.0
const FRAME := 12.0
const HALF := TILE * 4.0

## 0 when Sol sits at the bottom, PI when Luna does.
var angle := 0.0


func center_of(sq: int) -> Vector2:
	var flat := Vector2((sq & 7) - 3.5, 3.5 - (sq >> 3)) * TILE
	return flat.rotated(angle)


func square_at(local: Vector2) -> int:
	var flat := local.rotated(-angle)
	if absf(flat.x) >= HALF or absf(flat.y) >= HALF:
		return Chess.NO_SQUARE
	return Chess.square(int(floorf(flat.x / TILE)) + 4, 3 - int(floorf(flat.y / TILE)))


func is_flipped() -> bool:
	return cos(angle) < 0.0
