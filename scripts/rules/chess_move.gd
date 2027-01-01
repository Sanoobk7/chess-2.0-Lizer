class_name ChessMove
extends RefCounted
## One complete, unambiguous move.

enum Flag { NONE = 0, EN_PASSANT = 1, CASTLE = 2, DOUBLE_STEP = 4 }

var from := Chess.NO_SQUARE
var to := Chess.NO_SQUARE
var piece := 0
var captured := 0
var capture_square := Chess.NO_SQUARE
var promotion := Chess.Type.NONE
var flags := Flag.NONE
## Square of the spent ally whose movement is being used, or NO_SQUARE.
var lender := Chess.NO_SQUARE
## Movement type used when borrowed.
var borrowed_type := Chess.Type.NONE


func is_capture() -> bool:
	return captured != 0


func is_borrowed() -> bool:
	return lender != Chess.NO_SQUARE


func is_castle() -> bool:
	return flags & Flag.CASTLE != 0


func is_en_passant() -> bool:
	return flags & Flag.EN_PASSANT != 0


## Long algebraic form used by saves and tests, e.g. "e2e4" or "a7a8q".
func code() -> String:
	var text := Chess.square_name(from) + Chess.square_name(to)
	if promotion != Chess.Type.NONE:
		text += Chess.LETTERS[promotion].to_lower()
	return text
