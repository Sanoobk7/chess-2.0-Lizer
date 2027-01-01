extends TestCase
## Move generation against published classical perft numbers and against the
## independent C++ implementation in tools/sim.


func _perft(config: RulesConfig, fen: String, expected: Array[int]) -> void:
	var engine := RulesEngine.new(config)
	for i in expected.size():
		equal(engine.perft(BoardState.from_fen(fen), i + 1), expected[i], "perft %d of %s" % [i + 1, fen])


func test_classical_start() -> void:
	_perft(RulesConfig.classical(), BoardState.START, [20, 400, 8902])


func test_classical_castling_pins_and_promotion() -> void:
	_perft(RulesConfig.classical(), "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039])
	_perft(RulesConfig.classical(), "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264, 9467])


func test_classical_en_passant_discoveries() -> void:
	_perft(RulesConfig.classical(), "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812])


func test_afterglow_start() -> void:
	_perft(RulesConfig.new(), BoardState.START, [20, 400, 8256])


func _fixtures(path: String, config: RulesConfig) -> void:
	var engine := RulesEngine.new(config)
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var parts := line.split(";")
		var state := BoardState.from_fen(parts[0])
		equal(state.to_fen(), parts[0], "FEN round trip")
		equal(engine.legal_moves(state).size(), parts[1].to_int(), "moves of " + parts[0])
		if parts[1].to_int() > 0:
			equal(engine.perft(state, 2), parts[2].to_int(), "perft 2 of " + parts[0])
		equal(engine.in_check(state, state.side), parts[3] == "1", "check in " + parts[0])
		equal(engine.has_legal_move(state), parts[1].to_int() > 0, "has move in " + parts[0])


func test_random_afterglow_positions_match_reference_engine() -> void:
	_fixtures("res://tests/data/afterglow_positions.txt", RulesConfig.new())


func test_random_classical_positions_match_reference_engine() -> void:
	_fixtures("res://tests/data/classical_positions.txt", RulesConfig.classical())
