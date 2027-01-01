class_name DemoBoard
extends Control
## A cropped, silent BoardView that loops a short script on the real rules
## engine, so the manual cannot disagree with the game.

const GAP := 0.75

var _view := BoardView.new()
var _game: MatchState
var _fen: String
var _steps: Array[String]


## [param crop] is the visible region in squares: file, rank, width, height.
## Steps: "e2e4" plays, "?e2" selects, "!e2" is refused, "-" waits.
func _init(fen: String, crop: Rect2i, steps: Array[String]) -> void:
	_fen = fen
	_steps = steps
	custom_minimum_size = Vector2(crop.size) * BoardGeometry.TILE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.silent = true
	add_child(_view)
	_view.place(Vector2(4 - crop.position.x, crop.position.y + crop.size.y - 4) * BoardGeometry.TILE)


func _ready() -> void:
	_run()


func _run() -> void:
	while is_inside_tree():
		_view.reset()
		_game = MatchState.new(_fen)
		_view.sync(_game.current(), null, _game.engine)
		if not await _wait(GAP):
			return
		for step in _steps:
			if step.begins_with("?"):
				var sq := Chess.parse_square(step.substr(1))
				_view.select(sq, _game.legal_from(sq))
			elif step.begins_with("!"):
				_view.refuse(Chess.parse_square(step.substr(1)))
			elif step != "-" and _game.play_code(step):
				await _view.play_move(_game.last_move(), _game.current(), _game.engine)
			if not await _wait(GAP):
				return
		if _steps.is_empty() or not await _wait(GAP * 2.0):
			return


func _wait(seconds: float) -> bool:
	if not is_inside_tree():
		return false
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree()
