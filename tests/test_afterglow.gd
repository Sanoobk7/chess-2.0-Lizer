extends TestCase
## The rules that make this Chess 2.0: rest, lending and their edges.

var engine := RulesEngine.new()


func _codes(fen: String, square: String) -> Array[String]:
	var codes: Array[String] = []
	for move in engine.legal_moves_from(BoardState.from_fen(fen), Chess.parse_square(square)):
		codes.append(move.code())
	return codes


func _after(fen: String, code: String) -> BoardState:
	var state := BoardState.from_fen(fen)
	for move in engine.legal_moves(state):
		if move.code() == code:
			return engine.apply(state, move)
	check(false, "%s is not legal in %s" % [code, fen])
	return state


func test_moved_piece_rests_exactly_one_turn() -> void:
	var game := MatchState.new()
	check(game.play_code("g1f3"), "Nf3")
	check(game.play_code("g8f6"), "Nf6")
	check(not game.play_code("f3e5"), "the knight that just moved must rest")
	equal(game.engine.refusal(game.current(), Chess.parse_square("f3")), RulesEngine.Refusal.SPENT, "reason")
	check(game.play_code("d2d4"), "another piece moves")
	check(not game.play_code("f6e4"), "the opponent's knight rests too")
	check(game.play_code("d7d5"), "d5")
	check(game.play_code("f3e5"), "rested knight moves again")


func test_pawns_rest_and_king_never_does() -> void:
	var game := MatchState.new()
	for code: String in ["e2e4", "e7e5"]:
		game.play_code(code)
	check(not game.play_code("e4e5"), "blocked anyway")
	equal(game.engine.refusal(game.current(), Chess.parse_square("e4")), RulesEngine.Refusal.SPENT, "pawn rests")
	check(game.play_code("e1e2"), "king steps")
	equal(game.current().radiant[0], -1, "a king leaves no light")
	game.play_code("a7a6")
	check(game.play_code("e2e3"), "king steps twice in a row")


func test_neighbour_borrows_knight_move() -> void:
	# Sol knight on d4 is radiant; the rook on d3 touches it.
	var fen := "4k3/8/8/8/3N4/3R4/8/4K3 w - - 0 1 d4 -"
	check(_codes(fen, "d3").has("d3e5"), "rook leaps like a knight")
	check(_codes(fen, "d3").has("d3a3"), "and keeps its own movement")
	check(_codes(fen, "d4").is_empty(), "the lender itself rests")
	var move: ChessMove = null
	for candidate in engine.legal_moves_from(BoardState.from_fen(fen), Chess.parse_square("d3")):
		if candidate.code() == "d3e5":
			move = candidate
	check(move != null and move.is_borrowed(), "flagged as borrowed")
	equal(move.borrowed_type, Chess.Type.KNIGHT, "as a knight")
	equal(Notation.describe(engine, BoardState.from_fen(fen), move), "R(N)e5+", "notation")


func test_contact_is_diagonal_too_but_not_at_distance() -> void:
	check(_codes("4k3/8/8/8/3N4/4R3/8/4K3 w - - 0 1 d4 -", "e3").has("e3f5"), "diagonal contact lends")
	check(not _codes("4k3/8/8/8/3N4/8/4R3/4K3 w - - 0 1 d4 -", "e2").has("e2f4"), "two squares away does not")


func test_no_light_without_having_just_moved() -> void:
	check(not _codes("4k3/8/8/8/3N4/3R4/8/4K3 w - - 0 1 - -", "d3").has("d3e5"), "a rested knight does not lend")


func test_pawns_and_kings_neither_lend_nor_borrow() -> void:
	check(not _codes("4k3/8/8/8/3Q4/3P4/8/4K3 w - - 0 1 d4 -", "d3").has("d3a6"), "pawn does not borrow")
	check(not _codes("4k3/8/8/8/8/8/3KN3/8 w - - 0 1 e2 -", "d2").has("d2e4"), "king does not borrow")
	equal(_codes("4k3/8/8/3P4/3N4/8/8/4K3 w - - 0 1 d5 -", "d4").size(), 8, "pawn does not lend")


func test_capturing_the_lender_snuffs_the_light() -> void:
	# Luna bishop takes the radiant knight; the rook loses the knight move.
	var state := _after("4k3/8/5b2/8/3N4/2R5/8/4K3 b - - 0 1 d4 -", "f6d4")
	equal(state.radiant[0], -1, "light gone")
	equal(engine.lender_for(state, Chess.parse_square("c3")), -1, "nothing to borrow")


func test_borrowed_movement_gives_check() -> void:
	# The radiant knight on d4 lets the rook on c4 attack d6 like a knight.
	var state := BoardState.from_fen("8/8/3k4/8/2RN4/8/8/4K3 b - - 0 1 d4 -")
	check(engine.in_check(state, Chess.Side.LUNA), "rook checks like a knight")
	equal(engine.attackers_of(state, Chess.parse_square("d6"), Chess.Side.SOL), PackedInt32Array([26]), "from c4")


func test_spent_piece_still_checks_and_guards_against_kings() -> void:
	var state := BoardState.from_fen("4k3/8/8/8/8/8/8/4RK2 b - - 0 1 e1 -")
	check(engine.in_check(state, Chess.Side.LUNA), "a spent rook gives check")
	check(not _codes("8/8/8/8/3k4/4Q3/8/4R1K1 b - - 0 1 e1 -", "d4").has("d4e3"), "a spent rook guards the queen")


func test_exhausted_defender_allows_mate() -> void:
	# Back-rank check; only the spent rook could interpose, and it must rest.
	var fen := "R5k1/5ppp/8/8/3r4/8/8/6K1 b - - 0 1 a8 d4"
	var state := BoardState.from_fen(fen)
	check(not engine.has_legal_move(state), "exhaustion mate")
	equal(MatchState.new(fen).ending, MatchState.Ending.CHECKMATE, "ending")
	equal(engine.exhausted_rescuer(state), Chess.parse_square("d4"), "the rook is named as the exhausted rescuer")
	check(engine.has_legal_move(BoardState.from_fen(fen.replace(" d4", " -"))), "a rested rook would interpose")


func test_refusals_explain_themselves() -> void:
	var start := BoardState.start()
	equal(engine.refusal(start, Chess.parse_square("e4")), RulesEngine.Refusal.EMPTY, "empty")
	equal(engine.refusal(start, Chess.parse_square("e7")), RulesEngine.Refusal.NOT_YOURS, "not yours")
	equal(engine.refusal(start, Chess.parse_square("a1")), RulesEngine.Refusal.NO_MOVES, "blocked")
	equal(engine.refusal(start, Chess.parse_square("e2"), Chess.parse_square("e5")), RulesEngine.Refusal.UNREACHABLE, "too far")
	var pinned := BoardState.from_fen("4r1k1/8/8/8/8/8/4N3/4K3 w - - 0 1 - -")
	equal(engine.refusal(pinned, Chess.parse_square("e2"), Chess.parse_square("c3")), RulesEngine.Refusal.EXPOSES_KING, "pinned")
	var checked := BoardState.from_fen("4r1k1/8/8/8/8/8/N7/4K3 w - - 0 1 - -")
	equal(engine.refusal(checked, Chess.parse_square("a2"), Chess.parse_square("c3")), RulesEngine.Refusal.KING_IN_CHECK, "in check")


func test_castling_leaves_no_light() -> void:
	var state := _after("4k3/8/8/8/8/8/8/4K2R w K - 0 1 - -", "e1g1")
	equal(state.radiant[0], -1, "no radiant piece")
	equal(state.squares[5], Chess.Type.ROOK, "rook on f1")


func test_promoted_piece_is_radiant_as_its_new_self() -> void:
	var state := _after("7k/P7/1R6/8/8/8/8/4K3 w - - 0 1 - -", "a7a8n")
	equal(state.radiant[0], 56, "spent on arrival")
	equal(engine.lender_for(state, 41), -1, "b6 is not touching a8")
	state = _after("7k/P7/8/8/8/8/8/4K3 w - - 0 1 - -", "a7a8n")
	state.squares[49] = Chess.Type.ROOK
	equal(engine.lender_for(state, 49), 56, "b7 rook borrows from the new knight")
