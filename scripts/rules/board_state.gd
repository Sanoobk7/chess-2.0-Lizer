class_name BoardState
extends RefCounted
## Complete description of a position. Pure data plus (de)serialisation.
##
## The text form is FEN with two extra fields: the radiant (spent) square of
## Sol and of Luna, e.g. "... w KQkq - 0 1 f3 -".

const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 - -"

var squares := PackedInt32Array()
var side := Chess.Side.SOL
var castling := 0
var en_passant := Chess.NO_SQUARE
var quiet_moves := 0
var move_number := 1
var kings := PackedInt32Array([-1, -1])
## Square of the piece each side moved last: it is spent and radiates.
var radiant := PackedInt32Array([-1, -1])


func _init() -> void:
	squares.resize(64)


func copy() -> BoardState:
	var other := BoardState.new()
	other.squares = squares.duplicate()
	other.side = side
	other.castling = castling
	other.en_passant = en_passant
	other.quiet_moves = quiet_moves
	other.move_number = move_number
	other.kings = kings.duplicate()
	other.radiant = radiant.duplicate()
	return other


static func start() -> BoardState:
	return from_fen(START)


static func from_fen(fen: String) -> BoardState:
	var state := BoardState.new()
	var parts := fen.split(" ", false)
	var rank := 7
	var file := 0
	for symbol in parts[0]:
		if symbol == "/":
			rank -= 1
			file = 0
		elif symbol.is_valid_int():
			file += symbol.to_int()
		else:
			var type := Chess.LETTERS.find(symbol.to_upper())
			var owner_side := Chess.Side.SOL if symbol == symbol.to_upper() else Chess.Side.LUNA
			var sq := Chess.square(file, rank)
			state.squares[sq] = Chess.make_piece(owner_side, type)
			if type == Chess.Type.KING:
				state.kings[owner_side] = sq
			file += 1
	if parts.size() > 1:
		state.side = Chess.Side.LUNA if parts[1] == "b" else Chess.Side.SOL
	if parts.size() > 2:
		for i in 4:
			if parts[2].contains("KQkq"[i]):
				state.castling |= 1 << i
	if parts.size() > 3:
		state.en_passant = Chess.parse_square(parts[3])
	if parts.size() > 4:
		state.quiet_moves = parts[4].to_int()
	if parts.size() > 5:
		state.move_number = parts[5].to_int()
	if parts.size() > 7:
		state.radiant[0] = Chess.parse_square(parts[6])
		state.radiant[1] = Chess.parse_square(parts[7])
	return state


func placement() -> String:
	var rows: Array[String] = []
	for rank in range(7, -1, -1):
		var row := ""
		var empty := 0
		for file in 8:
			var piece := squares[rank * 8 + file]
			if piece == 0:
				empty += 1
				continue
			if empty > 0:
				row += str(empty)
				empty = 0
			var letter := Chess.LETTERS[absi(piece)]
			row += letter if piece > 0 else letter.to_lower()
		if empty > 0:
			row += str(empty)
		rows.append(row)
	return "/".join(rows)


func castling_text() -> String:
	var text := ""
	for i in 4:
		if castling & (1 << i):
			text += "KQkq"[i]
	return text if text != "" else "-"


func to_fen() -> String:
	return "%s %s %s %s %d %d %s %s" % [
		placement(), "w" if side == Chess.Side.SOL else "b", castling_text(),
		Chess.square_name(en_passant), quiet_moves, move_number,
		Chess.square_name(radiant[0]), Chess.square_name(radiant[1])]
