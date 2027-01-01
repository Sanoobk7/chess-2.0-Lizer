class_name MatchState
extends RefCounted
## History and result of one game. Owns every position since the start so undo,
## repetition and saving all read from the same record.

signal changed

enum Ending { NONE, CHECKMATE, STALEMATE, REPETITION, QUIET_LIMIT, INSUFFICIENT, RESIGNATION, AGREEMENT }

const SAVE_VERSION := 1

var engine := RulesEngine.new()
var positions: Array[BoardState] = []
var moves: Array[ChessMove] = []
var notations: Array[String] = []
var ending := Ending.NONE
## Winning side, or -1 while undecided or drawn.
var winner := -1

var _keys: Array[String] = []
var _start_fen := BoardState.START


func _init(start_fen := BoardState.START) -> void:
	restart(start_fen)


func restart(start_fen := BoardState.START) -> void:
	_start_fen = start_fen
	positions = [BoardState.from_fen(start_fen)]
	moves.clear()
	notations.clear()
	_keys = [engine.position_key(positions[0])]
	_update_ending()
	changed.emit()


func current() -> BoardState:
	return positions[-1]


func side_to_move() -> int:
	return current().side


func is_over() -> bool:
	return ending != Ending.NONE


func last_move() -> ChessMove:
	return moves[-1] if not moves.is_empty() else null


func legal_from(sq: int) -> Array[ChessMove]:
	if is_over() or sq < 0 or current().squares[sq] == 0 \
			or Chess.side_of(current().squares[sq]) != side_to_move():
		return []
	return engine.legal_moves_from(current(), sq)


## Plays a move after verifying it against the engine. Returns false if illegal.
func play(move: ChessMove) -> bool:
	var legal: ChessMove = null
	for candidate in legal_from(move.from):
		if candidate.code() == move.code():
			legal = candidate
			break
	if legal == null:
		return false
	notations.append(Notation.describe(engine, current(), legal))
	moves.append(legal)
	positions.append(engine.apply(current(), legal))
	_keys.append(engine.position_key(current()))
	_update_ending()
	changed.emit()
	return true


func play_code(code: String) -> bool:
	for move in engine.legal_moves(current()):
		if move.code() == code:
			return play(move)
	return false


func can_undo() -> bool:
	return not moves.is_empty()


func undo() -> ChessMove:
	if not can_undo():
		return null
	var move: ChessMove = moves.pop_back()
	positions.pop_back()
	notations.pop_back()
	_keys.pop_back()
	_update_ending()
	changed.emit()
	return move


func resign(side: int) -> void:
	if is_over():
		return
	ending = Ending.RESIGNATION
	winner = Chess.other(side)
	changed.emit()


func agree_draw() -> void:
	if is_over():
		return
	ending = Ending.AGREEMENT
	winner = -1
	changed.emit()


## Pieces of [param side] captured so far, strongest first.
func lost_by(side: int) -> Array[int]:
	var lost: Array[int] = []
	for move in moves:
		if move.captured != 0 and Chess.side_of(move.captured) == side:
			lost.append(absi(move.captured))
	lost.sort()
	lost.reverse()
	return lost


func _update_ending() -> void:
	winner = -1
	match engine.outcome(current(), _keys):
		RulesEngine.Outcome.CHECKMATE:
			ending = Ending.CHECKMATE
			winner = Chess.other(side_to_move())
		RulesEngine.Outcome.STALEMATE:
			ending = Ending.STALEMATE
		RulesEngine.Outcome.REPETITION:
			ending = Ending.REPETITION
		RulesEngine.Outcome.QUIET_LIMIT:
			ending = Ending.QUIET_LIMIT
		RulesEngine.Outcome.INSUFFICIENT:
			ending = Ending.INSUFFICIENT
		_:
			ending = Ending.NONE


func to_dictionary() -> Dictionary:
	var codes: Array[String] = []
	for move in moves:
		codes.append(move.code())
	return {"version": SAVE_VERSION, "start": _start_fen, "moves": codes}


## Rebuilds a match by replaying it, so a damaged save can never yield an
## illegal position. Returns null when the data does not replay cleanly.
static func from_dictionary(data: Dictionary) -> MatchState:
	if data.get("version") != SAVE_VERSION or not data.get("moves") is Array:
		return null
	var start: Variant = data.get("start")
	if start != BoardState.START:
		return null
	var state := MatchState.new()
	for code: Variant in data["moves"]:
		if not code is String or not state.play_code(code):
			return null
	return state
