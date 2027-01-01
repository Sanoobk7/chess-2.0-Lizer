class_name Chess
extends RefCounted
## Shared vocabulary of the rules layer. No scene or UI dependencies.

enum Side { SOL = 0, LUNA = 1 }
enum Type { NONE = 0, PAWN = 1, KNIGHT = 2, BISHOP = 3, ROOK = 4, QUEEN = 5, KING = 6 }

## Castling right bits.
const CASTLE_SOL_KING := 1
const CASTLE_SOL_QUEEN := 2
const CASTLE_LUNA_KING := 4
const CASTLE_LUNA_QUEEN := 8

const NO_SQUARE := -1
const PROMOTIONS: Array[int] = [Type.QUEEN, Type.KNIGHT, Type.ROOK, Type.BISHOP]
const TYPE_NAMES: Array[String] = ["", "Pawn", "Knight", "Bishop", "Rook", "Queen", "King"]
const LETTERS := " PNBRQK"


## Pieces are stored as signed integers: Sol positive, Luna negative, 0 empty.
static func make_piece(side: int, type: int) -> int:
	return type if side == Side.SOL else -type


static func side_of(piece: int) -> int:
	return Side.SOL if piece > 0 else Side.LUNA


static func type_of(piece: int) -> int:
	return absi(piece)


static func other(side: int) -> int:
	return 1 - side


static func square(file: int, rank: int) -> int:
	return rank * 8 + file


static func file_of(sq: int) -> int:
	return sq & 7


static func rank_of(sq: int) -> int:
	return sq >> 3


static func square_name(sq: int) -> String:
	if sq < 0:
		return "-"
	return char(97 + (sq & 7)) + str((sq >> 3) + 1)


static func parse_square(text: String) -> int:
	if text.length() != 2:
		return NO_SQUARE
	var file := text.unicode_at(0) - 97
	var rank := text.unicode_at(1) - 49
	if file < 0 or file > 7 or rank < 0 or rank > 7:
		return NO_SQUARE
	return square(file, rank)


static func side_name(side: int) -> String:
	return "Sol" if side == Side.SOL else "Luna"
