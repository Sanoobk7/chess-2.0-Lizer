extends TestCase
## Every way a game can finish.


func _ending(fen: String) -> int:
	return MatchState.new(fen).ending


func test_checkmate() -> void:
	var game := MatchState.new()
	for code: String in ["f2f3", "e7e5", "g2g4", "d8h4"]:
		check(game.play_code(code), code)
	equal(game.ending, MatchState.Ending.CHECKMATE, "fool's mate")
	equal(game.winner, Chess.Side.LUNA, "winner")
	equal(game.notations[-1], "Qh4#", "notation")
	check(not game.play_code("a2a3"), "no moves after the end")


func test_stalemate() -> void:
	equal(_ending("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1 f7 -"), MatchState.Ending.STALEMATE, "stalemate")
	equal(MatchState.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1 f7 -").winner, -1, "nobody wins")


func test_stalemate_when_only_spent_pieces_could_move() -> void:
	equal(_ending("7k/8/6Q1/p7/8/8/8/K7 b - - 0 1 g6 a5"), MatchState.Ending.STALEMATE, "exhausted pawn")
	equal(_ending("7k/8/6Q1/p7/8/8/8/K7 b - - 0 1 g6 -"), MatchState.Ending.NONE, "rested pawn can move")


func test_insufficient_material() -> void:
	equal(_ending("4k3/8/8/8/8/8/8/4K3 w - - 0 1 - -"), MatchState.Ending.INSUFFICIENT, "bare kings")
	equal(_ending("4k3/8/8/8/8/8/8/3NK3 w - - 0 1 - -"), MatchState.Ending.INSUFFICIENT, "lone knight")
	equal(_ending("2b1k3/8/8/8/8/8/8/4KB2 w - - 0 1 - -"), MatchState.Ending.INSUFFICIENT, "same-coloured bishops")
	equal(_ending("4kb2/8/8/8/8/8/8/4KB2 w - - 0 1 - -"), MatchState.Ending.NONE, "opposite bishops play on")
	equal(_ending("4k3/8/8/8/8/8/4P3/4K3 w - - 0 1 - -"), MatchState.Ending.NONE, "a pawn is enough")


func test_quiet_move_limit() -> void:
	var game := MatchState.new("4k3/8/8/8/8/8/8/R3K3 w - - 99 80 - -")
	equal(game.ending, MatchState.Ending.NONE, "not yet")
	game.play_code("a1a2")
	equal(game.ending, MatchState.Ending.QUIET_LIMIT, "fifty moves each")


func test_mate_beats_quiet_limit() -> void:
	var game := MatchState.new("k7/8/1K6/8/8/8/8/7R w - - 99 80 - -")
	game.play_code("h1h8")
	equal(game.ending, MatchState.Ending.CHECKMATE, "mate on the last move counts")


func test_repetition_needs_the_same_radiance() -> void:
	# Kings never tire, so shuffling kings repeats the position exactly.
	var game := MatchState.new("4k3/p7/8/8/8/8/P7/4K3 w - - 0 1 - -")
	var loop: Array[String] = ["e1d1", "e8d8", "d1e1", "d8e8"]
	for i in 8:
		equal(game.ending, MatchState.Ending.NONE, "before move %d" % i)
		game.play_code(loop[i % 4])
	equal(game.ending, MatchState.Ending.REPETITION, "third occurrence")


func test_single_piece_cannot_shuffle() -> void:
	var game := MatchState.new()
	for code: String in ["g1f3", "g8f6"]:
		game.play_code(code)
	check(not game.play_code("f3g1"), "the classical knight shuffle is impossible")


func test_resignation_and_agreement() -> void:
	var game := MatchState.new()
	game.resign(Chess.Side.SOL)
	equal(game.winner, Chess.Side.LUNA, "resigner loses")
	equal(game.legal_from(12).size(), 0, "board locked")
	game.restart()
	equal(game.ending, MatchState.Ending.NONE, "restart clears result")
	game.agree_draw()
	equal(game.ending, MatchState.Ending.AGREEMENT, "draw agreed")
