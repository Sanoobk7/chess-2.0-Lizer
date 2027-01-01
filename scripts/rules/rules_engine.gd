class_name RulesEngine
extends RefCounted
## The single authority on what is legal. Deterministic and scene-free.

enum Outcome { ONGOING, CHECKMATE, STALEMATE, REPETITION, QUIET_LIMIT, INSUFFICIENT }
enum Refusal { NONE, EMPTY, NOT_YOURS, SPENT, NO_MOVES, UNREACHABLE, KING_IN_CHECK, EXPOSES_KING }

const DIRECTION_FILE: Array[int] = [0, 1, 0, -1, 1, 1, -1, -1]
const DIRECTION_RANK: Array[int] = [1, 0, -1, 0, 1, -1, -1, 1]
const KNIGHT_FILE: Array[int] = [1, 2, 2, 1, -1, -2, -2, -1]
const KNIGHT_RANK: Array[int] = [2, 1, -1, -2, -2, -1, 1, 2]

## Square reached by one step in each of 8 directions (0-3 straight, 4-7 diagonal), or -1.
static var _step: Array[PackedInt32Array] = []
static var _knight: Array[PackedInt32Array] = []

var config: RulesConfig


func _init(rules: RulesConfig = null) -> void:
	config = rules if rules != null else RulesConfig.new()
	if _step.is_empty():
		_build_tables()


static func _build_tables() -> void:
	for sq in 64:
		var steps := PackedInt32Array()
		var jumps := PackedInt32Array()
		for d in 8:
			var f := (sq & 7) + DIRECTION_FILE[d]
			var r := (sq >> 3) + DIRECTION_RANK[d]
			steps.append(r * 8 + f if f >= 0 and f < 8 and r >= 0 and r < 8 else -1)
			f = (sq & 7) + KNIGHT_FILE[d]
			r = (sq >> 3) + KNIGHT_RANK[d]
			if f >= 0 and f < 8 and r >= 0 and r < 8:
				jumps.append(r * 8 + f)
		_step.append(steps)
		_knight.append(jumps)


# --- Afterglow -------------------------------------------------------------

## Only officers (knight, bishop, rook, queen) lend or borrow movement.
static func is_officer(type: int) -> bool:
	return type >= Chess.Type.KNIGHT and type <= Chess.Type.QUEEN


func is_spent(state: BoardState, sq: int) -> bool:
	if not config.spent_rest or sq < 0 or state.squares[sq] == 0:
		return false
	return state.radiant[Chess.side_of(state.squares[sq])] == sq


## The square lending movement to the piece on [param sq], or NO_SQUARE.
func lender_for(state: BoardState, sq: int) -> int:
	if not config.spent_lends:
		return Chess.NO_SQUARE
	var piece := state.squares[sq]
	if not is_officer(absi(piece)):
		return Chess.NO_SQUARE
	var light := state.radiant[Chess.side_of(piece)]
	if light < 0 or light == sq or not is_officer(absi(state.squares[light])):
		return Chess.NO_SQUARE
	return light if _step[sq].has(light) else Chess.NO_SQUARE


## Friendly pieces currently borrowing from the radiant piece of [param side].
func borrowers(state: BoardState, side: int) -> PackedInt32Array:
	var result := PackedInt32Array()
	var light := state.radiant[side]
	if light < 0:
		return result
	for sq in _step[light]:
		if sq >= 0 and state.squares[sq] != 0 and Chess.side_of(state.squares[sq]) == side \
				and lender_for(state, sq) == light:
			result.append(sq)
	return result


# --- Attack detection ------------------------------------------------------

static func _moves_along(type: int, direction: int) -> bool:
	if type == Chess.Type.QUEEN:
		return true
	return type == (Chess.Type.ROOK if direction < 4 else Chess.Type.BISHOP)


## Could [param by] capture a king standing on [param target]? Spent pieces count:
## exhaustion never makes a square safe for a king.
func is_attacked(state: BoardState, target: int, by: int) -> bool:
	return not attackers_of(state, target, by, true).is_empty()


func attackers_of(state: BoardState, target: int, by: int, first_only := false) -> PackedInt32Array:
	var found := PackedInt32Array()
	var squares := state.squares
	var sign_by := 1 if by == Chess.Side.SOL else -1
	for sq in _knight[target]:
		var piece := squares[sq] * sign_by
		if piece > 0 and (piece == Chess.Type.KNIGHT or _borrowed_type(state, sq) == Chess.Type.KNIGHT):
			found.append(sq)
			if first_only:
				return found
	for d in 8:
		var sq := _step[target][d]
		var distance := 1
		while sq >= 0:
			var piece := squares[sq] * sign_by
			if piece != 0:
				if piece > 0:
					var hit := _moves_along(piece, d)
					if not hit and distance == 1:
						hit = piece == Chess.Type.KING or (piece == Chess.Type.PAWN \
							and d >= 4 and DIRECTION_RANK[d] == -sign_by)
					if not hit:
						hit = _moves_along(_borrowed_type(state, sq), d)
					if hit:
						found.append(sq)
						if first_only:
							return found
				break
			sq = _step[sq][d]
			distance += 1
	return found


func _borrowed_type(state: BoardState, sq: int) -> int:
	var light := lender_for(state, sq)
	return absi(state.squares[light]) if light >= 0 else Chess.Type.NONE


func in_check(state: BoardState, side: int) -> bool:
	return state.kings[side] >= 0 and is_attacked(state, state.kings[side], Chess.other(side))


# --- Move generation -------------------------------------------------------

func legal_moves(state: BoardState) -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	for sq in 64:
		if state.squares[sq] != 0 and Chess.side_of(state.squares[sq]) == state.side:
			moves.append_array(legal_moves_from(state, sq))
	return moves


func legal_moves_from(state: BoardState, sq: int) -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	if is_spent(state, sq):
		return moves
	for move in pseudo_moves_from(state, sq):
		if not leaves_king_exposed(state, move):
			moves.append(move)
	return moves


func has_legal_move(state: BoardState) -> bool:
	for sq in 64:
		if state.squares[sq] == 0 or Chess.side_of(state.squares[sq]) != state.side or is_spent(state, sq):
			continue
		for move in pseudo_moves_from(state, sq):
			if not leaves_king_exposed(state, move):
				return true
	return false


func leaves_king_exposed(state: BoardState, move: ChessMove) -> bool:
	return in_check(apply(state, move), state.side)


## Moves that obey movement rules for the piece on [param sq], ignoring turn,
## exhaustion and king safety.
func pseudo_moves_from(state: BoardState, sq: int) -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	var piece := state.squares[sq]
	if piece == 0:
		return moves
	var type := absi(piece)
	match type:
		Chess.Type.PAWN:
			_pawn_moves(state, sq, moves)
			return moves
		Chess.Type.KING:
			_king_moves(state, sq, moves)
			return moves
	_officer_moves(state, sq, type, Chess.NO_SQUARE, moves, PackedByteArray())
	var light := lender_for(state, sq)
	if light >= 0:
		var seen := PackedByteArray()
		seen.resize(64)
		for move in moves:
			seen[move.to] = 1
		_officer_moves(state, sq, absi(state.squares[light]), light, moves, seen)
	return moves


func _officer_moves(state: BoardState, sq: int, as_type: int, light: int, moves: Array[ChessMove], seen: PackedByteArray) -> void:
	# `seen` marks squares already reachable natively; empty when nothing is excluded.
	var filter := not seen.is_empty()
	var side := Chess.side_of(state.squares[sq])
	if as_type == Chess.Type.KNIGHT:
		for to in _knight[sq]:
			if not (filter and seen[to] == 1) and (state.squares[to] == 0 or Chess.side_of(state.squares[to]) != side):
				moves.append(_move(state, sq, to, light, as_type))
		return
	for d in 8:
		if not _moves_along(as_type, d):
			continue
		var to := _step[sq][d]
		while to >= 0:
			var blocker := state.squares[to]
			if (blocker == 0 or Chess.side_of(blocker) != side) and not (filter and seen[to] == 1):
				moves.append(_move(state, sq, to, light, as_type))
			if blocker != 0:
				break
			to = _step[to][d]


func _move(state: BoardState, from: int, to: int, light := Chess.NO_SQUARE, as_type := 0) -> ChessMove:
	var move := ChessMove.new()
	move.from = from
	move.to = to
	move.piece = state.squares[from]
	move.captured = state.squares[to]
	if move.captured != 0:
		move.capture_square = to
	if light >= 0:
		move.lender = light
		move.borrowed_type = as_type
	return move


func _pawn_moves(state: BoardState, sq: int, moves: Array[ChessMove]) -> void:
	var side := Chess.side_of(state.squares[sq])
	var forward := 8 if side == Chess.Side.SOL else -8
	var ahead := sq + forward
	if ahead < 0 or ahead > 63:
		return
	if state.squares[ahead] == 0:
		_add_pawn_move(_move(state, sq, ahead), moves)
		var home := 1 if side == Chess.Side.SOL else 6
		if sq >> 3 == home and state.squares[ahead + forward] == 0:
			var double := _move(state, sq, ahead + forward)
			double.flags = ChessMove.Flag.DOUBLE_STEP
			moves.append(double)
	for offset in [-1, 1]:
		var file: int = (sq & 7) + offset
		if file < 0 or file > 7:
			continue
		var to: int = ahead + offset
		var target := state.squares[to]
		if target != 0 and Chess.side_of(target) != side:
			_add_pawn_move(_move(state, sq, to), moves)
		elif target == 0 and to == state.en_passant and side == state.side:
			var move := _move(state, sq, to)
			move.flags = ChessMove.Flag.EN_PASSANT
			move.capture_square = to - forward
			move.captured = state.squares[move.capture_square]
			moves.append(move)


func _add_pawn_move(move: ChessMove, moves: Array[ChessMove]) -> void:
	var rank := move.to >> 3
	if rank != 0 and rank != 7:
		moves.append(move)
		return
	for type in Chess.PROMOTIONS:
		var promoted := ChessMove.new()
		promoted.from = move.from
		promoted.to = move.to
		promoted.piece = move.piece
		promoted.captured = move.captured
		promoted.capture_square = move.capture_square
		promoted.promotion = type
		moves.append(promoted)


func _king_moves(state: BoardState, sq: int, moves: Array[ChessMove]) -> void:
	var side := Chess.side_of(state.squares[sq])
	for to in _step[sq]:
		if to >= 0 and (state.squares[to] == 0 or Chess.side_of(state.squares[to]) != side):
			moves.append(_move(state, sq, to))
	var home := 0 if side == Chess.Side.SOL else 56
	var rights := state.castling >> (side * 2)
	if sq != home + 4 or rights & 3 == 0:
		return
	var foe := Chess.other(side)
	if is_attacked(state, sq, foe):
		return
	if rights & 1 and state.squares[home + 5] == 0 and state.squares[home + 6] == 0 \
			and not is_attacked(state, home + 5, foe):
		var move := _move(state, sq, home + 6)
		move.flags = ChessMove.Flag.CASTLE
		moves.append(move)
	if rights & 2 and state.squares[home + 3] == 0 and state.squares[home + 2] == 0 \
			and state.squares[home + 1] == 0 and not is_attacked(state, home + 3, foe):
		var move := _move(state, sq, home + 2)
		move.flags = ChessMove.Flag.CASTLE
		moves.append(move)


# --- Applying moves --------------------------------------------------------

## Returns the position after [param move]; the input is never modified.
func apply(state: BoardState, move: ChessMove) -> BoardState:
	var next := state.copy()
	var side := Chess.side_of(move.piece)
	var foe := Chess.other(side)
	var type := absi(move.piece)
	next.squares[move.from] = 0
	if move.captured != 0:
		next.squares[move.capture_square] = 0
		if next.radiant[foe] == move.capture_square:
			next.radiant[foe] = Chess.NO_SQUARE
	next.squares[move.to] = move.piece if move.promotion == Chess.Type.NONE \
		else Chess.make_piece(side, move.promotion)
	next.en_passant = (move.from + move.to) >> 1 if move.flags & ChessMove.Flag.DOUBLE_STEP else Chess.NO_SQUARE
	if move.is_castle():
		var rook := castle_rook(move)
		next.squares[rook.y] = next.squares[rook.x]
		next.squares[rook.x] = 0
	if type == Chess.Type.KING:
		next.kings[side] = move.to
		next.castling &= ~(3 << (side * 2))
	next.castling &= ~(_corner_right(move.from) | _corner_right(move.to))
	# The king never tires, so moving (or castling) it leaves no light behind.
	next.radiant[side] = Chess.NO_SQUARE if type == Chess.Type.KING else move.to
	next.quiet_moves = 0 if move.captured != 0 or type == Chess.Type.PAWN else state.quiet_moves + 1
	if side == Chess.Side.LUNA:
		next.move_number += 1
	next.side = foe
	return next


## Rook origin (x) and destination (y) squares of a castling move.
static func castle_rook(move: ChessMove) -> Vector2i:
	if move.to > move.from:
		return Vector2i(move.from + 3, move.from + 1)
	return Vector2i(move.from - 4, move.from - 1)


static func _corner_right(sq: int) -> int:
	match sq:
		0: return Chess.CASTLE_SOL_QUEEN
		7: return Chess.CASTLE_SOL_KING
		56: return Chess.CASTLE_LUNA_QUEEN
		63: return Chess.CASTLE_LUNA_KING
	return 0


# --- Game end --------------------------------------------------------------

## Identity of a position for repetition: same pieces, same player to move,
## same possible moves. Who is spent is therefore part of the position.
func position_key(state: BoardState) -> String:
	var en_passant := "-"
	if state.en_passant >= 0 and _en_passant_is_possible(state):
		en_passant = Chess.square_name(state.en_passant)
	return "%s %d %d %s %d %d" % [state.placement(), state.side, state.castling, en_passant,
		state.radiant[0], state.radiant[1]]


func _en_passant_is_possible(state: BoardState) -> bool:
	for sq in 64:
		if state.squares[sq] == Chess.make_piece(state.side, Chess.Type.PAWN):
			for move in legal_moves_from(state, sq):
				if move.is_en_passant():
					return true
	return false


## [param history] holds the keys of every position so far, including this one.
func outcome(state: BoardState, history: Array[String]) -> Outcome:
	if not has_legal_move(state):
		return Outcome.CHECKMATE if in_check(state, state.side) else Outcome.STALEMATE
	if has_insufficient_material(state):
		return Outcome.INSUFFICIENT
	if state.quiet_moves >= config.quiet_move_limit:
		return Outcome.QUIET_LIMIT
	if history.count(position_key(state)) >= config.repetition_limit:
		return Outcome.REPETITION
	return Outcome.ONGOING


## The spent piece that could have saved the king of the mated player if it were
## rested, or NO_SQUARE. Lets the game explain an exhaustion mate.
func exhausted_rescuer(state: BoardState) -> int:
	var spent := state.radiant[state.side]
	if spent < 0 or not config.spent_rest:
		return Chess.NO_SQUARE
	for move in pseudo_moves_from(state, spent):
		if not leaves_king_exposed(state, move):
			return spent
	return Chess.NO_SQUARE


## Material with which no sequence of legal moves can produce checkmate.
func has_insufficient_material(state: BoardState) -> bool:
	var knights := 0
	var bishop_colours := 0
	var minors := 0
	for sq in 64:
		match absi(state.squares[sq]):
			Chess.Type.PAWN, Chess.Type.ROOK, Chess.Type.QUEEN:
				return false
			Chess.Type.KNIGHT:
				knights += 1
				minors += 1
			Chess.Type.BISHOP:
				bishop_colours |= 1 << (((sq & 7) + (sq >> 3)) & 1)
				minors += 1
	return minors <= 1 or (knights == 0 and bishop_colours != 3)


# --- Explanations ----------------------------------------------------------

## Why the piece on [param from] cannot go to [param to] (or move at all when
## [param to] is NO_SQUARE). Lets the UI explain itself without judging rules.
func refusal(state: BoardState, from: int, to := Chess.NO_SQUARE) -> Refusal:
	var piece := state.squares[from] if from >= 0 else 0
	if piece == 0:
		return Refusal.EMPTY
	if Chess.side_of(piece) != state.side:
		return Refusal.NOT_YOURS
	if is_spent(state, from):
		return Refusal.SPENT
	var checked := in_check(state, state.side)
	var reachable := false
	for move in pseudo_moves_from(state, from):
		if to >= 0 and move.to != to:
			continue
		if not leaves_king_exposed(state, move):
			return Refusal.NONE
		reachable = true
	if reachable:
		return Refusal.KING_IN_CHECK if checked else Refusal.EXPOSES_KING
	return Refusal.NO_MOVES if to < 0 else Refusal.UNREACHABLE


func perft(state: BoardState, depth: int) -> int:
	var moves := legal_moves(state)
	if depth <= 1:
		return moves.size()
	var total := 0
	for move in moves:
		total += perft(apply(state, move), depth - 1)
	return total
