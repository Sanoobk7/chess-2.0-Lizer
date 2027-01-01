class_name BoardInput
extends Node
## Turns touches into board gestures: tap, or press-drag-release. Uses mouse
## events, which Godot emulates from the first finger only, so a second finger
## can never cause a double move.

signal pressed(square: int)
signal dragged(global_point: Vector2)
signal released(square: int, was_drag: bool)

const DRAG_THRESHOLD := 9.0

var view: BoardView
var enabled := false:
	set(value):
		enabled = value
		if not value:
			_down = false

var _down := false
var _dragging := false
var _origin := Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point := _to_canvas(event.position)
		var square := view.square_at(point)
		if event.pressed:
			_down = true
			_dragging = false
			_origin = point
			pressed.emit(square)
		elif _down:
			_down = false
			released.emit(square, _dragging)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _down:
		var point := _to_canvas(event.position)
		if not _dragging and point.distance_to(_origin) > DRAG_THRESHOLD:
			_dragging = true
		if _dragging:
			dragged.emit(point)
		get_viewport().set_input_as_handled()


func _to_canvas(point: Vector2) -> Vector2:
	return view.get_canvas_transform().affine_inverse() * point
