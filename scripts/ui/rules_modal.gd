class_name RulesModal
extends Modal
## The manual: five short pages, demonstrated rather than described.

var _page := 0
var _page_body := UiKit.column(8)
var _previous: Button
var _next: Button
var _counter := UiKit.label("", Palette.MUTED, true)
var _pages: Array[Dictionary] = [
	{
		"title": "STILL CHESS",
		"fen": BoardState.START, "crop": Rect2i(1, 0, 7, 3), "steps": ["e2e4", "-", "-"] as Array[String],
		"text": ["Same board, same pieces, same moves. Checkmate wins.", "Two new rules change how you use them."],
	},
	{
		"title": "1. MOVE, THEN REST",
		"fen": "4k3/4p3/8/8/8/8/3P4/4K1N1 w - - 0 1 - -", "crop": Rect2i(2, 0, 6, 4),
		"steps": ["g1f3", "e8d8", "!f3", "d2d4", "-"] as Array[String],
		"text": ["The piece you just moved is SPENT. It cannot move on your next turn.",
			"So every move is a commitment: you cannot run with the same piece twice. Kings never tire."],
	},
	{
		"title": "2. LEND YOUR LIGHT",
		"fen": "7k/8/8/4p3/8/2R5/4N3/K7 w - - 0 1 - -", "crop": Rect2i(1, 1, 6, 4),
		"steps": ["e2d4", "h8g8", "?c3", "-", "c3e4", "-"] as Array[String],
		"text": ["A spent knight, bishop, rook or queen GLOWS. Your officers touching it, diagonals too, may also move the way it does.",
			"Here a rook leaps like a knight. Diamonds mark borrowed moves."],
	},
	{
		"title": "FINE PRINT",
		"fen": "", "text": [
			"Pawns get spent too, but pawns and kings never lend or borrow.",
			"A spent piece still gives check and still guards squares against the enemy king.",
			"Borrowed moves capture and give check like any other move.",
			"Capture the glowing piece and its light goes out.",
			"A spent piece cannot rescue its king. That can be mate!"],
	},
	{
		"title": "ENDING THE GAME",
		"fen": "", "text": [
			"Checkmate wins. Castling, en passant and promotion work as usual.",
			"Draws: stalemate (also when only a spent piece could move), the same position three times, 50 moves each without a capture or pawn move, or too few pieces to mate.",
			"Notation: R(N)e5 is a rook that borrowed a knight's leap."],
	},
]


func _init() -> void:
	super()
	_page_body.custom_minimum_size = Vector2(300, 356)
	body.add_child(_page_body)
	body.add_child(_counter)
	var buttons := UiKit.row(6)
	_previous = UiKit.button("Back", _turn.bind(-1))
	_next = UiKit.button("Next", _turn.bind(1), true)
	for button: Button in [_previous, _next]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)
	body.add_child(buttons)
	_show()


func _turn(step: int) -> void:
	_page += step
	if _page < 0 or _page >= _pages.size():
		close()
		return
	_show()


func _show() -> void:
	for child in _page_body.get_children():
		child.queue_free()
	var page := _pages[_page]
	_page_body.add_child(UiKit.heading(page["title"]))
	if page["fen"] != "":
		_page_body.add_child(DemoBoard.new(page["fen"], page["crop"], page["steps"]))
	for text: String in page["text"]:
		_page_body.add_child(UiKit.paragraph(text))
	_counter.text = "%d / %d" % [_page + 1, _pages.size()]
	_previous.text = "Close" if _page == 0 else "Back"
	_next.text = "Play" if _page == _pages.size() - 1 else "Next"
