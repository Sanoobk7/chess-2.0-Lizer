class_name BoardOverlay
extends Node2D
## Everything painted on the stone beneath the pieces: light, hints, warnings.
## Every cue differs in shape as well as colour.

const FILL := preload("res://assets/sprites/effects/fill.png")
const FRAME := preload("res://assets/sprites/effects/frame.png")
const SELECT := preload("res://assets/sprites/effects/select.png")
const DOT := preload("res://assets/sprites/effects/dot.png")
const DIAMOND := preload("res://assets/sprites/effects/diamond.png")
const CAPTURE := preload("res://assets/sprites/effects/capture.png")
const CAPTURE_BORROWED := preload("res://assets/sprites/effects/capture_borrowed.png")
const HATCH := preload("res://assets/sprites/effects/hatch.png")
const RADIANCE := preload("res://assets/sprites/effects/radiance.png")
const CONDUIT := preload("res://assets/sprites/effects/conduit.png")
const FRAMES := 4
const FRAME_SECONDS := 0.18

var geometry: BoardGeometry
var selected := Chess.NO_SQUARE
var hovered := Chess.NO_SQUARE
var hints: Array[ChessMove] = []
var hints_hostile := false
var last_from := Chess.NO_SQUARE
var last_to := Chess.NO_SQUARE
var last_side := Chess.Side.SOL
var threatened := PackedInt32Array()
var checked_king := Chess.NO_SQUARE
var checkers := PackedInt32Array()
## Square of each side's radiant officer, or -1, and who borrows from it.
var lights := PackedInt32Array([-1, -1])
var borrowers: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## Light strength per side; animated when a light kindles.
var light_level := PackedFloat32Array([1.0, 1.0])
## Radius in squares of the victory light, and its colour and origin.
var wave_radius := -1.0
var wave_color := Color.WHITE
var wave_origin := 0

var _frame := 0
var _clock := 0.0


func _process(delta: float) -> void:
	# Ambient animation advances in discrete steps, so most frames need no redraw.
	_clock += delta
	if _clock < FRAME_SECONDS:
		return
	_clock = 0.0
	if not Settings.effects_enabled():
		return
	_frame = (_frame + 1) % FRAMES
	if lights[0] >= 0 or lights[1] >= 0 or checked_king >= 0:
		queue_redraw()


func clear_selection() -> void:
	selected = Chess.NO_SQUARE
	hovered = Chess.NO_SQUARE
	hints = []
	queue_redraw()


func _draw() -> void:
	if wave_radius >= 0.0:
		_draw_wave()
	for side in 2:
		_draw_light(side)
	if last_to >= 0:
		var tint := Palette.glow(last_side)
		_stamp(FILL, last_from, Color(tint, 0.16))
		_stamp(FILL, last_to, Color(tint, 0.20))
		_stamp(FRAME, last_from, Color(tint, 0.55))
	for sq in threatened:
		_stamp(HATCH, sq, Color(Palette.DANGER, 0.42))
	if checked_king >= 0:
		var pulse := 0.34 + 0.10 * absi(_frame - 2)
		_stamp(FILL, checked_king, Color(Palette.DANGER, pulse))
		_stamp(CAPTURE, checked_king, Palette.DANGER)
		for sq in checkers:
			_stamp(FRAME, sq, Palette.DANGER)
	if hovered >= 0:
		_stamp(FILL, hovered, Color(1, 1, 1, 0.22))
	if selected >= 0:
		_stamp(FILL, selected, Color(1, 1, 1, 0.18))
		_stamp(SELECT, selected, Color.WHITE)
	_draw_hints()


func _stamp(texture: Texture2D, sq: int, color: Color) -> void:
	if sq >= 0:
		var size := texture.get_size()
		draw_texture(texture, (geometry.center_of(sq) - size * 0.5).round(), color)


func _draw_light(side: int) -> void:
	var light := lights[side]
	if light < 0:
		return
	var tint := Palette.glow(side)
	var level := light_level[side]
	var size := RADIANCE.get_size()
	var cell := Vector2(size.x / FRAMES, size.y)
	var center := geometry.center_of(light)
	# The light only ever reaches the eight touching squares, clipped to the board.
	var area := Rect2(center - cell * 0.5, cell)
	var board := Rect2(-BoardGeometry.HALF, -BoardGeometry.HALF, BoardGeometry.HALF * 2, BoardGeometry.HALF * 2)
	var visible_area := area.intersection(board)
	var source := Rect2(visible_area.position - area.position + Vector2(cell.x * _frame, 0), visible_area.size)
	draw_texture_rect_region(RADIANCE, visible_area, source, Color(tint, 0.62 * level))
	_stamp(FILL, light, Color(tint, 0.30 * level))
	for sq in borrowers[side]:
		_stamp(SELECT, sq, Color(tint, 0.95 * level))
		_draw_conduit(center, geometry.center_of(sq), Color(Palette.pale(side), level))


func _draw_conduit(from: Vector2, to: Vector2, color: Color) -> void:
	var height := CONDUIT.get_size().y
	var span := from.distance_to(to)
	var width := BoardGeometry.TILE
	draw_set_transform(from, (to - from).angle())
	draw_texture_rect_region(CONDUIT, Rect2((span - width) * 0.5, -height * 0.5, width, height),
		Rect2(width * _frame, 0, width, height), color)
	draw_set_transform(Vector2.ZERO)


func _draw_hints() -> void:
	var drawn := {}
	for move in hints:
		if drawn.has(move.to):
			continue
		drawn[move.to] = true
		var color := Palette.MOVE_HINT
		if hints_hostile:
			color = Palette.DANGER
		elif move.is_borrowed():
			color = Palette.pale(Chess.side_of(move.piece))
		if move.is_capture():
			_stamp(CAPTURE_BORROWED if move.is_borrowed() else CAPTURE, move.to, color)
		else:
			# A dark twin one pixel lower keeps markers readable on pale stone.
			var marker := DIAMOND if move.is_borrowed() else DOT
			draw_texture(marker, (geometry.center_of(move.to) - marker.get_size() * 0.5 + Vector2(0, 1)).round(),
				Color(0.05, 0.03, 0.09, 0.75))
			_stamp(marker, move.to, color)


func _draw_wave() -> void:
	for sq in 64:
		var distance := Vector2((sq & 7) - (wave_origin & 7), (sq >> 3) - (wave_origin >> 3)).length()
		if distance <= wave_radius:
			var heat := clampf(1.0 - (wave_radius - distance) * 0.22, 0.20, 0.75)
			_stamp(FILL, sq, Color(wave_color, heat))
