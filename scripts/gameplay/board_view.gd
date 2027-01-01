class_name BoardView
extends Node2D
## Shows a BoardState and plays its transitions. It is told what happened and
## never decides what is allowed.

signal settled

const BOARD := preload("res://assets/sprites/board/board.png")
const ROTATION_SECONDS := 0.46
const COORDINATE_FONT := preload("res://assets/fonts/body.ttf")

## Demonstration boards are seen but not heard or felt.
var silent := false
var geometry := BoardGeometry.new()
var overlay := BoardOverlay.new()
var effects := BoardEffects.new()
var badges := BorrowBadges.new()

var _ground := Sprite2D.new()
var _turning_ground := Sprite2D.new()
var _coordinates := Node2D.new()
var _layer := Node2D.new()
var _pieces: Dictionary[int, PieceSprite] = {}
var _rest_position := Vector2.ZERO
var _kick: Tween
var _selected: PieceSprite
var _bob: Tween
var _glint_timer := Timer.new()


func _ready() -> void:
	_ground.texture = BOARD
	_turning_ground.texture = BOARD
	_turning_ground.visible = false
	_layer.y_sort_enabled = true
	overlay.geometry = geometry
	badges.overlay = overlay
	for child: Node in [_ground, _turning_ground, _coordinates, overlay, _layer, badges, effects]:
		add_child(child)
	_coordinates.draw.connect(_draw_coordinates)
	_glint_timer.wait_time = 2.6
	_glint_timer.timeout.connect(_sweep_random_glint)
	add_child(_glint_timer)
	_glint_timer.start()
	Settings.changed.connect(_on_settings_changed)


func place(at: Vector2) -> void:
	_rest_position = at
	position = at


func square_at(global_point: Vector2) -> int:
	return geometry.square_at(to_local(global_point))


func piece_at(sq: int) -> PieceSprite:
	return _pieces.get(sq)


# --- Synchronising with a position ------------------------------------------

## Rebuilds every sprite from [param state]. Used at start, after undo and as
## the safety net after each animation.
func sync(state: BoardState, last: ChessMove, engine: RulesEngine) -> void:
	for sq in 64:
		var piece := state.squares[sq]
		var sprite: PieceSprite = _pieces.get(sq)
		if sprite != null and (piece == 0 or Chess.make_piece(sprite.side, sprite.type) != piece):
			sprite.queue_free()
			_pieces.erase(sq)
			sprite = null
		if piece != 0 and sprite == null:
			sprite = PieceSprite.new()
			_layer.add_child(sprite)
			sprite.setup(piece, sq)
			sprite.upside_down = sprite.side == badges.upside_down_side
			_pieces[sq] = sprite
	_arrange_pieces()
	show_status(state, last, engine, 0.0)


## Updates light, spent shading, check and last-move marks without moving pieces.
func show_status(state: BoardState, last: ChessMove, engine: RulesEngine, seconds: float) -> void:
	for sq: int in _pieces:
		_pieces[sq].set_spent(engine.is_spent(state, sq), seconds)
		_pieces[sq].clear_outline()
	for side in 2:
		var light := state.radiant[side]
		var is_lamp := light >= 0 and RulesEngine.is_officer(absi(state.squares[light]))
		var changed := overlay.lights[side] != (light if is_lamp else -1)
		overlay.lights[side] = light if is_lamp else -1
		overlay.borrowers[side] = engine.borrowers(state, side) if is_lamp else PackedInt32Array()
		badges.lender_types[side] = absi(state.squares[light]) if is_lamp else 0
		if is_lamp and changed and seconds > 0.0:
			_kindle(side, seconds)
		else:
			overlay.light_level[side] = 1.0
	overlay.last_from = last.from if last != null else Chess.NO_SQUARE
	overlay.last_to = last.to if last != null else Chess.NO_SQUARE
	if last != null:
		overlay.last_side = Chess.side_of(last.piece) as Chess.Side
	overlay.checked_king = Chess.NO_SQUARE
	overlay.checkers = PackedInt32Array()
	if engine.in_check(state, state.side):
		overlay.checked_king = state.kings[state.side]
		overlay.checkers = engine.attackers_of(state, overlay.checked_king, Chess.other(state.side))
		_pieces[overlay.checked_king].set_outline(Palette.DANGER)
	overlay.queue_redraw()
	badges.queue_redraw()


func _kindle(side: int, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(level: float) -> void:
		overlay.light_level[side] = level
		overlay.queue_redraw(), 0.0, 1.0, seconds)


func set_threats(squares: PackedInt32Array) -> void:
	overlay.threatened = squares
	overlay.queue_redraw()


# --- Selection ---------------------------------------------------------------

func select(sq: int, moves: Array[ChessMove], hostile := false) -> void:
	deselect()
	overlay.selected = sq
	overlay.hints = moves if Settings.is_on("show_moves") or hostile else [] as Array[ChessMove]
	overlay.hints_hostile = hostile
	overlay.queue_redraw()
	_selected = piece_at(sq)
	if _selected == null or hostile:
		return
	_selected.set_outline(Color.WHITE)
	_bob = create_tween()
	_bob.tween_property(_selected, "lift", 7.0, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Settings.effects_enabled():
		_bob.tween_callback(_hover_selected)


func _hover_selected() -> void:
	_bob = create_tween().set_loops()
	_bob.tween_property(_selected, "lift", 5.0, 0.55).set_trans(Tween.TRANS_SINE)
	_bob.tween_property(_selected, "lift", 7.0, 0.55).set_trans(Tween.TRANS_SINE)


func deselect() -> void:
	if _bob != null:
		_bob.kill()
		_bob = null
	if is_instance_valid(_selected):
		if overlay.checked_king == _selected.square:
			_selected.set_outline(Palette.DANGER)
		else:
			_selected.clear_outline()
		_selected.lift = 0.0
		_selected.position = geometry.center_of(_selected.square)
		_selected.z_index = 0
	_selected = null
	overlay.clear_selection()


func drag_selected_to(global_point: Vector2) -> void:
	if _selected == null:
		return
	if _bob != null:
		_bob.kill()
	_selected.z_index = 1
	_selected.position = to_local(global_point) + Vector2(0, 6)
	_selected.lift = 16.0
	var over := square_at(global_point)
	if overlay.hovered != over:
		overlay.hovered = over
		overlay.queue_redraw()


## Shakes a piece that refuses to act.
func refuse(sq: int) -> void:
	var sprite := piece_at(sq)
	if sprite == null:
		return
	var home := geometry.center_of(sq)
	var tween := create_tween()
	for offset: float in [-3.0, 3.0, -2.0, 0.0]:
		tween.tween_property(sprite, "position", home + Vector2(offset, 0), 0.035)


# --- Playing a move ------------------------------------------------------------

## Animates [param move]; [param state] is the position after it. The signal
## "settled" fires when the board is ready for input again.
func play_move(move: ChessMove, state: BoardState, engine: RulesEngine, dragged := false) -> void:
	var mover := piece_at(move.from)
	deselect()
	var victim := piece_at(move.capture_square) if move.is_capture() else null
	var speed := Settings.motion_scale()
	_pieces.erase(move.from)
	if victim != null:
		_pieces.erase(move.capture_square)
	_pieces[move.to] = mover
	mover.square = move.to
	if speed > 0.0:
		mover.z_index = 1
		if move.is_borrowed():
			_show_borrowing(move, mover)
			await get_tree().create_timer(0.16 * speed).timeout
		_retire_light(mover.side)
		if move.is_castle():
			_slide_castling_rook(move, speed)
		if not dragged:
			_sound(&"play", ["leap" if _leaps(move, mover) else "slide"])
			await PieceAnimator.travel(mover, geometry.center_of(move.to), move, speed)
		else:
			await PieceAnimator.drop(mover, geometry.center_of(move.to), speed)
		mover.z_index = 0
	if victim != null:
		_strike(victim, move)
	else:
		_play_move_sound(mover)
	if move.promotion != Chess.Type.NONE:
		mover.set_type(move.promotion)
		mover.flash(Palette.pale(mover.side), 0.35)
		effects.rise(mover.position, Palette.pale(mover.side), 18)
		_sound(&"play", ["promote"])
	sync(state, move, engine)
	show_status(state, move, engine, 0.22 * speed)
	if speed > 0.0:
		await PieceAnimator.settle(mover, speed, victim != null)
	settled.emit()


## The side's old light ends the moment its next piece sets off.
func _retire_light(side: int) -> void:
	overlay.lights[side] = Chess.NO_SQUARE
	overlay.borrowers[side] = PackedInt32Array()
	overlay.queue_redraw()
	badges.queue_redraw()


func _show_borrowing(move: ChessMove, mover: PieceSprite) -> void:
	var color := Palette.pale(mover.side)
	effects.transfer(geometry.center_of(move.lender), geometry.center_of(move.from), color)
	mover.flash(color, 0.28)
	_sound(&"play", ["borrow"])


func _slide_castling_rook(move: ChessMove, speed: float) -> void:
	var squares := RulesEngine.castle_rook(move)
	var rook := piece_at(squares.x)
	_pieces.erase(squares.x)
	_pieces[squares.y] = rook
	rook.square = squares.y
	create_tween().tween_property(rook, "position", geometry.center_of(squares.y), 0.26 * speed) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _leaps(move: ChessMove, mover: PieceSprite) -> bool:
	var style := move.borrowed_type if move.is_borrowed() else mover.type
	return PieceLibrary.of(style).travel == PieceDefinition.Travel.LEAP


func _play_move_sound(mover: PieceSprite) -> void:
	if mover.type == Chess.Type.KNIGHT:
		_sound(&"play", ["move_knight"])
	else:
		var pitch := 1.16 - 0.06 * mover.type
		_sound(&"play_variant", ["move", 3, pitch])


func _strike(victim: PieceSprite, move: ChessMove) -> void:
	var at := geometry.center_of(move.capture_square)
	var blow := (geometry.center_of(move.to) - geometry.center_of(move.from)).normalized()
	var weight := PieceLibrary.of(victim.type).weight
	effects.burst(at, Palette.pale(Chess.side_of(move.piece)), 0.8 + 0.25 * weight)
	effects.shatter(at, victim.side, blow, weight)
	victim.queue_free()
	if weight >= 1.3:
		_sound(&"play", ["capture_heavy"])
	else:
		_sound(&"play_variant", ["capture", 2, 1.12 - 0.1 * weight])
	_vibrate(int(18 * weight))
	_kick_board(blow * (1.5 + 1.8 * weight))


func _kick_board(offset: Vector2) -> void:
	if not Settings.effects_enabled() or Settings.motion_scale() == 0.0:
		return
	if _kick != null:
		_kick.kill()
	position = _rest_position + offset
	_kick = create_tween()
	_kick.tween_property(self, "position", _rest_position, 0.20) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Runs an undone move backwards, then resynchronises.
func play_undo(move: ChessMove, state: BoardState, last: ChessMove, engine: RulesEngine) -> void:
	deselect()
	var mover := piece_at(move.to)
	var speed := Settings.motion_scale()
	if mover != null and speed > 0.0:
		var tween := create_tween()
		tween.tween_property(mover, "position", geometry.center_of(move.from), 0.18 * speed) \
			.set_trans(Tween.TRANS_CUBIC)
		await tween.finished
	_sound(&"play_variant", ["move", 3, 0.85])
	sync(state, last, engine)
	settled.emit()


# --- Check and checkmate ---------------------------------------------------------

func alarm(king_square: int) -> void:
	var king := piece_at(king_square)
	_sound(&"play", ["check"])
	_vibrate(35)
	if king == null or Settings.motion_scale() == 0.0:
		return
	king.flash(Palette.DANGER, 0.45)
	effects.burst(king.position, Palette.DANGER, 1.25)
	refuse(king_square)


## The loser's king falls and the winner's light floods the board.
func play_checkmate(loser: int, state: BoardState) -> void:
	var king := piece_at(state.kings[loser])
	var winner := Chess.other(loser)
	overlay.wave_origin = state.kings[loser]
	overlay.wave_color = Palette.glow(winner)
	_sound(&"duck", [2.4])
	_sound(&"play", ["checkmate", 1.0, 0.0])
	_vibrate(120)
	if Settings.motion_scale() == 0.0:
		king.set_spent(true, 0.0)
		_set_wave(12.0)
		return
	king.flash(Color.WHITE, 0.5)
	effects.burst(king.position, Palette.pale(winner), 1.7)
	_kick_board(Vector2(0, 5))
	var tween := create_tween()
	tween.tween_interval(0.28)
	var fall := 1.0 if geometry.center_of(king.square).x < 100.0 else -1.0
	tween.tween_property(king, "rotation", fall * 0.12, 0.16).set_trans(Tween.TRANS_SINE)
	tween.tween_property(king, "rotation", fall * 1.45, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_callback(king.set_spent.bind(true, 0.5))
	tween.parallel().tween_method(_set_wave, 0.0, 12.0, 0.95)
	tween.tween_callback(effects.rise.bind(king.position, Palette.pale(winner), 26))
	tween.tween_interval(0.35)
	await tween.finished


func _set_wave(radius: float) -> void:
	overlay.wave_radius = radius
	overlay.queue_redraw()


func reset() -> void:
	deselect()
	for sq: int in _pieces:
		_pieces[sq].queue_free()
	_pieces.clear()
	_set_wave(-1.0)


# --- Orientation --------------------------------------------------------------------

## Turns the board so [param side] sits at the bottom.
func face(side: int, animated: bool) -> void:
	var target := 0.0 if side == Chess.Side.SOL else PI
	var speed := Settings.motion_scale()
	if is_equal_approx(geometry.angle, target):
		return
	if not animated or speed == 0.0:
		_set_angle(target)
		_coordinates.queue_redraw()
		return
	# Always turn the same way round so the motion reads as "passing the board".
	var from := geometry.angle if target > 0.0 else geometry.angle - TAU
	_turning_ground.visible = true
	_turning_ground.modulate.a = 1.0
	_coordinates.visible = false
	badges.visible = false
	var tween := create_tween()
	tween.tween_method(_turn.bind(from, target), 0.0, 1.0, ROTATION_SECONDS * speed) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	_set_angle(target)
	scale = Vector2.ONE
	_coordinates.visible = true
	_coordinates.queue_redraw()
	badges.visible = true
	var fade := create_tween()
	fade.tween_property(_turning_ground, "modulate:a", 0.0, 0.10)
	fade.tween_callback(_turning_ground.hide)


func _turn(progress: float, from: float, to: float) -> void:
	var angle := lerpf(from, to, progress)
	_set_angle(angle)
	# The static board underneath is hidden by the turning copy, which starts
	# and ends aligned with it because a half turn maps the grid onto itself.
	_turning_ground.rotation = angle - from
	_ground.visible = false if progress < 1.0 else true
	scale = Vector2.ONE * (1.0 - 0.20 * sin(progress * PI))


func _set_angle(angle: float) -> void:
	geometry.angle = angle
	_arrange_pieces()
	overlay.queue_redraw()
	badges.queue_redraw()


func _arrange_pieces() -> void:
	for sq: int in _pieces:
		_pieces[sq].position = geometry.center_of(sq)


## In tabletop seating Luna's pieces face the player across the table.
func set_tabletop(enabled: bool) -> void:
	badges.upside_down_side = Chess.Side.LUNA if enabled else -1
	for sq: int in _pieces:
		_pieces[sq].upside_down = enabled and _pieces[sq].side == Chess.Side.LUNA
	badges.queue_redraw()


func _draw_coordinates() -> void:
	if not Settings.is_on("show_coordinates"):
		return
	var edge := BoardGeometry.HALF + BoardGeometry.FRAME * 0.5
	var flipped := geometry.is_flipped()
	for i in 8:
		var along := (i - 3.5) * BoardGeometry.TILE
		var file := 7 - i if flipped else i
		var rank := i if flipped else 7 - i
		_draw_mark(char(97 + file), Vector2(along, edge))
		_draw_mark(str(rank + 1), Vector2(-edge, along))


func _draw_mark(text: String, at: Vector2) -> void:
	var width := COORDINATE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_coordinates.draw_string(COORDINATE_FONT, (at + Vector2(-width * 0.5, 4.5 if at.y < BoardGeometry.HALF else 4.0)).round(), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("d6a860"))


func _sweep_random_glint() -> void:
	if not Settings.effects_enabled() or _pieces.is_empty():
		return
	var sprite: PieceSprite = _pieces.values().pick_random()
	sprite.sweep_glint(0.55)


func _on_settings_changed() -> void:
	_coordinates.queue_redraw()
	overlay.queue_redraw()


func _sound(method: StringName, arguments: Array) -> void:
	if not silent:
		Audio.callv(method, arguments)


func _vibrate(milliseconds: int) -> void:
	if not silent:
		Settings.vibrate(milliseconds)
