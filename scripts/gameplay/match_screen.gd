class_name MatchScreen
extends Screen
## Conducts a game: gestures in, MatchState decides, BoardView and HUD show.

const ENDING_TEXT := {
	MatchState.Ending.CHECKMATE: "%s wins by checkmate. Moves: %d",
	MatchState.Ending.RESIGNATION: "%s wins by resignation. Moves: %d",
	MatchState.Ending.STALEMATE: "Stalemate: no legal move, no check.",
	MatchState.Ending.REPETITION: "The same position occurred three times.",
	MatchState.Ending.QUIET_LIMIT: "Fifty moves each without a capture or pawn move.",
	MatchState.Ending.INSUFFICIENT: "Too few pieces left to force mate.",
	MatchState.Ending.AGREEMENT: "Agreed by both players.",
}

## Set before adding to the tree to resume a game.
var game := MatchState.new()

@onready var _view: BoardView = $BoardView
@onready var _input: BoardInput = $BoardInput
@onready var _hud: MatchHud = $Hud

var _selected := Chess.NO_SQUARE
var _moves: Array[ChessMove] = []
var _press_square := Chess.NO_SQUARE
var _deselect_on_release := false


func _ready() -> void:
	_input.view = _view
	_input.pressed.connect(_on_pressed)
	_input.dragged.connect(_on_dragged)
	_input.released.connect(_on_released)
	_hud.action.connect(_on_action)
	Settings.changed.connect(_apply_settings)
	get_viewport().size_changed.connect(_layout)
	_view.sync(game.current(), game.last_move(), game.engine)
	_apply_seating()
	Audio.play_music("match")
	_begin_turn()
	if not Settings.is_on("seen_rules"):
		Settings.set_value("seen_rules", true)
		open(RulesModal.new())


# --- Layout and seating -------------------------------------------------------

func _is_tabletop() -> bool:
	return Settings.get_value("seating") == Settings.Seating.TABLETOP


func _bottom_side() -> int:
	return Chess.Side.SOL if _is_tabletop() else game.side_to_move()


func _apply_settings() -> void:
	_apply_seating()
	if _input.enabled:
		_hud.show_match(game)


func _apply_seating() -> void:
	_view.set_tabletop(_is_tabletop())
	if _input.enabled or game.is_over():
		_view.face(_bottom_side(), false)
		_layout()


func _layout() -> void:
	_hud.set_bottom(_bottom_side(), _is_tabletop())
	_hud.address(game.side_to_move())
	_hud.arrange(UiKit.safe_rect(self))
	_view.place(_hud.board_center)


# --- Turn flow -------------------------------------------------------------------

func _begin_turn() -> void:
	_view.face(_bottom_side(), false)
	_layout()
	_hud.show_match(game)
	_set_busy(game.is_over())
	_refresh_threats()


func _set_busy(busy: bool) -> void:
	_input.enabled = not busy and not game.is_over()
	_hud.set_busy(busy and not game.is_over(), game.can_undo() and _undo_policy() != Settings.UndoPolicy.OFF)


func _play(move: ChessMove, dragged: bool) -> void:
	_clear_selection()
	if not game.play(move):
		_reject(move.from, move.to)
		return
	_set_busy(true)
	_view.set_threats(PackedInt32Array())
	MatchStorage.store(game)
	await _view.play_move(game.last_move(), game.current(), game.engine, dragged)
	_hud.show_match(game)
	var state := game.current()
	if game.is_over():
		await _finish()
		return
	if game.engine.in_check(state, state.side):
		_view.alarm(state.kings[state.side])
		if Settings.motion_scale() > 0.0:
			await get_tree().create_timer(0.38 * Settings.motion_scale()).timeout
	await _hand_over()


## Passes control: cover screen if wanted, otherwise banner and board turn.
func _hand_over() -> void:
	var side := game.side_to_move()
	if Settings.is_on("privacy_screen"):
		var cover := open(PassScreen.new(side))
		cover.face_across(_is_tabletop() and side == Chess.Side.LUNA)
		_view.face(_bottom_side(), false)
		_layout()
		await cover.closed
	else:
		Audio.play("turn")
		_hud.announce_turn(side)
		if not _is_tabletop():
			await _view.face(side, true)
		elif Settings.motion_scale() > 0.0:
			await get_tree().create_timer(0.2).timeout
	_begin_turn()


func _finish() -> void:
	MatchStorage.clear()
	_set_busy(true)
	if game.ending == MatchState.Ending.CHECKMATE:
		await _view.play_checkmate(game.side_to_move(), game.current())
	else:
		Audio.duck(1.6)
		Audio.play("draw", 1.0, 0.0)
	_set_busy(false)
	_show_result()


func _show_result() -> void:
	var title := "DRAW"
	var message := tr(ENDING_TEXT[game.ending])
	if game.winner >= 0:
		title = "CHECKMATE" if game.ending == MatchState.Ending.CHECKMATE else "GAME OVER"
		message = message % [Chess.side_name(game.winner), ceili(game.moves.size() / 2.0)]
	if game.ending == MatchState.Ending.CHECKMATE:
		var rescuer := game.engine.exhausted_rescuer(game.current())
		if rescuer >= 0:
			message += "\n" + tr("The %s on %s could have helped, but it was spent.") % [_name_at(rescuer), Chess.square_name(rescuer)]
	open(ChoiceModal.new(title, message, [
		["Rematch", _restart, true],
		["See the board", Callable()],
		["Main menu", _leave],
	]))


func _restart() -> void:
	MatchStorage.clear()
	_clear_selection()
	_view.reset()
	game.restart()
	_view.sync(game.current(), null, game.engine)
	_begin_turn()


func _leave() -> void:
	MatchStorage.store(game)
	navigate.emit(&"menu")


# --- Selecting and moving -----------------------------------------------------------

func _own_piece(sq: int) -> bool:
	return sq >= 0 and game.current().squares[sq] != 0 \
		and Chess.side_of(game.current().squares[sq]) == game.side_to_move()


func _moves_to(sq: int) -> Array[ChessMove]:
	return _moves.filter(func(move: ChessMove) -> bool: return move.to == sq)


func _on_pressed(sq: int) -> void:
	_press_square = sq
	_deselect_on_release = sq == _selected
	if _own_piece(sq) and sq != _selected:
		_select(sq)
	elif _selected >= 0 and not _moves_to(sq).is_empty():
		_view.overlay.hovered = sq
		_view.overlay.queue_redraw()


func _on_dragged(point: Vector2) -> void:
	if _selected >= 0 and _press_square == _selected:
		_view.drag_selected_to(point)


func _on_released(sq: int, was_drag: bool) -> void:
	if was_drag and _selected >= 0 and _press_square == _selected:
		if sq >= 0 and sq != _selected:
			if not _moves_to(sq).is_empty():
				_commit(sq, true)
				return
			_reject(_selected, sq)
		_view.select(_selected, _moves)
		return
	if sq != _press_square:
		_view.overlay.hovered = Chess.NO_SQUARE
		_view.overlay.queue_redraw()
	elif _selected >= 0 and sq != _selected:
		if sq < 0:
			_clear_selection()
		elif not _moves_to(sq).is_empty():
			_commit(sq, false)
		elif not _own_piece(sq):
			_reject(_selected, sq)
	elif _selected >= 0 and _deselect_on_release:
		_clear_selection()
	elif _selected < 0 and not _own_piece(sq):
		_inspect(sq)


func _select(sq: int) -> void:
	_clear_selection()
	_moves = game.legal_from(sq)
	if _moves.is_empty():
		_reject(sq, Chess.NO_SQUARE)
		return
	_selected = sq
	_view.select(sq, _moves)
	Audio.play("select")
	var state := game.current()
	var light := game.engine.lender_for(state, sq)
	if light >= 0:
		_hud.say(tr("%s may also move like the %s") % [_name_at(sq), _name_at(light)],
			Palette.pale(state.side))
	else:
		_hud.clear_message()


func _clear_selection() -> void:
	_selected = Chess.NO_SQUARE
	_moves = []
	_view.deselect()


func _commit(sq: int, dragged: bool) -> void:
	var options := _moves_to(sq)
	if options.size() == 1:
		_play(options[0], dragged)
		return
	var side := game.side_to_move()
	_view.select(_selected, _moves)
	var picker := open(PromotionModal.new(side)) as PromotionModal
	picker.face_across(_is_tabletop() and side == Chess.Side.LUNA)
	picker.chosen.connect(func(type: int) -> void:
		for option in options:
			if option.promotion == type:
				_play(option, false))


func _name_at(sq: int) -> String:
	return tr(Chess.TYPE_NAMES[absi(game.current().squares[sq])])


## Says why something is impossible, in the words of the rules engine.
func _reject(from: int, to: int) -> void:
	var text := ""
	match game.engine.refusal(game.current(), from, to):
		RulesEngine.Refusal.SPENT:
			text = tr("This %s is spent. It rests this turn.") % _name_at(from)
		RulesEngine.Refusal.NO_MOVES:
			text = tr("This %s has nowhere to go.") % _name_at(from)
		RulesEngine.Refusal.UNREACHABLE:
			text = tr("The %s cannot reach %s.") % [_name_at(from), Chess.square_name(to)]
		RulesEngine.Refusal.KING_IN_CHECK:
			text = "You are in check. That does not stop it."
		RulesEngine.Refusal.EXPOSES_KING:
			text = "That would leave your King in check."
	_hud.say(text, Color("ff9a86"))
	_view.refuse(from)
	Audio.play("invalid")
	Settings.vibrate(12)


## Shows where an enemy piece could strike.
func _inspect(sq: int) -> void:
	_view.deselect()
	_hud.clear_message()
	if sq < 0 or game.current().squares[sq] == 0:
		return
	var state := game.current()
	Audio.play("select", 0.8)
	if game.engine.is_spent(state, sq):
		_view.select(sq, [], true)
		_hud.say(tr("Enemy %s is spent: it rests next turn.") % _name_at(sq))
		return
	_view.select(sq, game.engine.pseudo_moves_from(state, sq), true)
	_hud.say(tr("Enemy %s: squares it can reach") % _name_at(sq))


func _refresh_threats() -> void:
	var squares := PackedInt32Array()
	if _hud.threats_on() and not game.is_over():
		var state := game.current()
		for sq in 64:
			if game.engine.is_attacked(state, sq, Chess.other(state.side)):
				squares.append(sq)
	_view.set_threats(squares)


# --- Toolbar ---------------------------------------------------------------------------

func _on_action(action_name: StringName) -> void:
	match action_name:
		&"menu":
			_open_menu()
		&"moves":
			open(MovesModal.new(game.notations))
		&"undo":
			_request_undo()
		&"threats":
			_refresh_threats()
			if _hud.threats_on():
				_hud.say(tr("Hatched squares are attacked by %s") % Chess.side_name(Chess.other(game.side_to_move())))
		&"rules":
			open(RulesModal.new())


func _open_menu() -> void:
	if game.is_over():
		_show_result()
		return
	var side := game.side_to_move()
	var options: Array[Array] = [["Resume", Callable(), true]]
	# Ending the game mid-animation would race the board, so wait for the turn.
	if _input.enabled:
		options.append(["Agree a draw", _offer_draw])
		options.append([tr("%s resigns") % Chess.side_name(side), _confirm_resign])
		options.append(["Restart", _confirm_restart])
	options.append(["Settings", func() -> void: open(SettingsModal.new())])
	options.append(["Save and quit to menu", _leave])
	open(ChoiceModal.new("PAUSED", "", options))


func _offer_draw() -> void:
	var dialog := open(AgreementModal.new("DRAW?", "Both players must agree.")) as AgreementModal
	dialog.agreed.connect(func() -> void:
		game.agree_draw()
		_conclude_without_move())


func _confirm_resign() -> void:
	var side := game.side_to_move()
	open(ChoiceModal.new("RESIGN?", tr("%s gives up the game.") % Chess.side_name(side), [
		["Keep playing", Callable(), true],
		["Resign", func() -> void:
			game.resign(side)
			_conclude_without_move()],
	]))


func _conclude_without_move() -> void:
	_clear_selection()
	_hud.show_match(game)
	_refresh_threats()
	_finish()


func _confirm_restart() -> void:
	open(ChoiceModal.new("RESTART?", "This game will be lost.", [
		["Keep playing", Callable(), true],
		["Restart", _restart],
	]))


func _undo_policy() -> int:
	return Settings.get_value("undo_policy")


func _request_undo() -> void:
	if not game.can_undo():
		return
	if _undo_policy() == Settings.UndoPolicy.FREE:
		_undo()
		return
	var message := tr("Return to the position before %s?") % game.notations[-1]
	var dialog := open(AgreementModal.new("TAKE BACK?", message)) as AgreementModal
	dialog.agreed.connect(_undo)


func _undo() -> void:
	_clear_selection()
	_set_busy(true)
	_view.set_threats(PackedInt32Array())
	if game.is_over():
		# Clears the fallen king and the victory light.
		_view.reset()
		_view.sync(game.current(), game.last_move(), game.engine)
	var move := game.undo()
	MatchStorage.store(game)
	await _view.play_undo(move, game.current(), game.last_move(), game.engine)
	if not _is_tabletop():
		await _view.face(game.side_to_move(), true)
	_begin_turn()


func _on_back() -> void:
	_open_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		MatchStorage.store(game)
