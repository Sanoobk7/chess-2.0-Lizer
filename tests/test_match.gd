extends TestCase
## Match bookkeeping: undo, save/restore, special moves and long random games.


func test_undo_restores_everything() -> void:
	var game := MatchState.new()
	var fens: Array[String] = [game.current().to_fen()]
	var generator := RandomNumberGenerator.new()
	generator.seed = 42
	for i in 60:
		var moves := game.engine.legal_moves(game.current())
		if moves.is_empty():
			break
		game.play(moves[generator.randi() % moves.size()])
		fens.append(game.current().to_fen())
	while game.can_undo():
		equal(game.current().to_fen(), fens.pop_back(), "position before undo")
		game.undo()
	equal(game.current().to_fen(), BoardState.START, "back to start")
	equal(game.notations.size(), 0, "notation emptied")


func test_en_passant_and_castling_and_promotion() -> void:
	var game := MatchState.new("4k3/3p4/8/4P3/8/8/8/4K2R b K - 0 1 - -")
	check(game.play_code("d7d5"), "double step")
	check(game.play_code("e5d6"), "en passant")
	equal(game.notations[-1], "exd6", "notation")
	equal(game.current().squares[Chess.parse_square("d5")], 0, "pawn removed")
	equal(game.lost_by(Chess.Side.LUNA), [Chess.Type.PAWN] as Array[int], "recorded as lost")
	check(game.play_code("e8d8"), "king")
	check(game.play_code("e1g1"), "castles")
	equal(game.notations[-1], "O-O", "castle notation")
	var promo := MatchState.new("8/P6k/8/8/8/8/8/K7 w - - 0 1 - -")
	equal(promo.legal_from(48).size(), 4, "four promotions")
	check(promo.play_code("a7a8n"), "underpromotion")
	equal(promo.notations[-1], "a8=N", "promotion notation")


func test_cannot_castle_through_borrowed_attack() -> void:
	# The bishop on e3 covers f1 only by borrowing from the spent knight on f4.
	var engine := RulesEngine.new()
	for case: Array in [["f4", false], ["-", true]]:
		var state := BoardState.from_fen("4k3/8/8/8/5n2/4b3/5P2/4K2R w K - 0 1 - " + case[0])
		var castles := engine.legal_moves(state).any(func(move: ChessMove) -> bool: return move.is_castle())
		equal(castles, case[1], "castling with light on " + case[0])


func test_save_round_trip() -> void:
	var game := MatchState.new()
	for code: String in ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4"]:
		check(game.play_code(code), code)
	var json := JSON.stringify(game.to_dictionary())
	var loaded := MatchState.from_dictionary(JSON.parse_string(json))
	check(loaded != null, "loads")
	equal(loaded.current().to_fen(), game.current().to_fen(), "same position")
	equal(loaded.notations, game.notations, "same notation")


func test_damaged_saves_are_rejected() -> void:
	check(MatchState.from_dictionary({}) == null, "empty")
	check(MatchState.from_dictionary({"version": 1, "start": BoardState.START, "moves": ["e2e5"]}) == null, "illegal move")
	check(MatchState.from_dictionary({"version": 1, "start": BoardState.START, "moves": [7]}) == null, "wrong type")


func test_illegal_move_objects_are_refused() -> void:
	var game := MatchState.new()
	var forged := ChessMove.new()
	forged.from = 0
	forged.to = 56
	forged.piece = Chess.Type.ROOK
	check(not game.play(forged), "forged move refused")
	equal(game.moves.size(), 0, "nothing recorded")


func test_random_games_keep_invariants() -> void:
	var generator := RandomNumberGenerator.new()
	generator.seed = 2024
	for i in 12:
		var game := MatchState.new()
		while not game.is_over() and game.moves.size() < 160:
			var moves := game.engine.legal_moves(game.current())
			var mover := game.side_to_move()
			check(game.play(moves[generator.randi() % moves.size()]), "legal move accepted")
			var state := game.current()
			check(not game.engine.in_check(state, mover), "never leaves own king attacked")
			equal(absi(state.squares[state.kings[0]]), Chess.Type.KING, "Sol king tracked")
			equal(state.squares[state.kings[1]], -Chess.Type.KING, "Luna king tracked")
			for side in 2:
				var light := state.radiant[side]
				check(light < 0 or (state.squares[light] != 0 and Chess.side_of(state.squares[light]) == side),
					"light always belongs to a living piece")
