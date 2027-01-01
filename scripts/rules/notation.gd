class_name Notation
extends RefCounted
## Standard algebraic notation with one addition: a borrowed move names the
## lender's type in brackets, e.g. "R(N)xc6" is a rook leaping like a knight.


static func describe(engine: RulesEngine, before: BoardState, move: ChessMove) -> String:
	var after := engine.apply(before, move)
	return _body(engine, before, move) + _suffix(engine, after)


static func _body(engine: RulesEngine, before: BoardState, move: ChessMove) -> String:
	if move.is_castle():
		return "O-O" if move.to > move.from else "O-O-O"
	var type := absi(move.piece)
	var text := ""
	if type == Chess.Type.PAWN:
		if move.is_capture():
			text = Chess.square_name(move.from)[0]
	else:
		text = Chess.LETTERS[type] + _disambiguation(engine, before, move)
		if move.is_borrowed():
			text += "(%s)" % Chess.LETTERS[move.borrowed_type]
	if move.is_capture():
		text += "x"
	text += Chess.square_name(move.to)
	if move.promotion != Chess.Type.NONE:
		text += "=" + Chess.LETTERS[move.promotion]
	return text


static func _disambiguation(engine: RulesEngine, before: BoardState, move: ChessMove) -> String:
	var same_file := false
	var same_rank := false
	var rivals := false
	for sq in 64:
		if sq == move.from or before.squares[sq] != move.piece:
			continue
		for other in engine.legal_moves_from(before, sq):
			if other.to == move.to:
				rivals = true
				same_file = same_file or (sq & 7) == (move.from & 7)
				same_rank = same_rank or (sq >> 3) == (move.from >> 3)
				break
	if not rivals:
		return ""
	var square := Chess.square_name(move.from)
	if not same_file:
		return square[0]
	if not same_rank:
		return square[1]
	return square


static func _suffix(engine: RulesEngine, after: BoardState) -> String:
	if not engine.in_check(after, after.side):
		return ""
	return "+" if engine.has_legal_move(after) else "#"
