class_name BorrowBadges
extends Node2D
## Small tags above the pieces showing which movement a borrower gains.

const PLATE_SIZE := Vector2(15, 15)

var overlay: BoardOverlay
var lender_types := PackedInt32Array([0, 0])
var upside_down_side := -1


func _draw() -> void:
	for side in 2:
		if overlay.lights[side] < 0:
			continue
		var glyph := PieceLibrary.of(lender_types[side]).glyph
		for sq in overlay.borrowers[side]:
			var flip := -1.0 if side == upside_down_side else 1.0
			var corner := overlay.geometry.center_of(sq) + Vector2(13.5, -13.5) * flip
			var rect := Rect2((corner - PLATE_SIZE * 0.5).round(), PLATE_SIZE)
			draw_rect(rect, Palette.INK)
			draw_rect(rect.grow(-1), Palette.glow(side))
			draw_rect(rect.grow(-2), Palette.INK)
			draw_set_transform(rect.get_center(), PI if flip < 0.0 else 0.0)
			draw_texture_rect(glyph, Rect2(-6, -6, 12, 12), false, Palette.pale(side))
			draw_set_transform(Vector2.ZERO)
