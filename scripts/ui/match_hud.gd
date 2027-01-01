class_name MatchHud
extends Control
## Everything around the board: plates, message lines, toolbar, turn banner.

signal action(name: StringName)

const TOOLS: Array[Array] = [
	[&"menu", "Menu", "menu"], [&"moves", "Moves", "list"], [&"undo", "Undo", "undo"],
	[&"threats", "Threats", "eye"], [&"rules", "Rules", "book"],
]
const MESSAGE_SECONDS := 3.2
const TOOLBAR_HEIGHT := 52.0
const MESSAGE_HEIGHT := 20.0
const BOARD_SIZE := 360.0

## Centre of the board in canvas units; the screen places the board there.
var board_center := Vector2.ZERO

var _plates: Array[PlayerPlate] = []
var _messages: Array[Label] = []
var _toolbar := UiKit.row(4)
var _tools: Dictionary[StringName, Button] = {}
var _banner := PanelContainer.new()
var _banner_text := UiKit.heading("")
var _banner_tween: Tween
var _bottom_side := Chess.Side.SOL
var _tabletop := false
var _idle_message := ""
var _message_timer := Timer.new()


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for side in 2:
		var plate := PlayerPlate.new()
		plate.setup(side)
		_plates.append(plate)
		add_child(plate)
	for i in 2:
		var message := UiKit.label("", Palette.TEXT, true)
		message.size = Vector2(BOARD_SIZE, MESSAGE_HEIGHT)
		message.pivot_offset = message.size * 0.5
		message.add_theme_color_override("font_shadow_color", Palette.INK)
		_messages.append(message)
		add_child(message)
	for tool in TOOLS:
		var button := UiKit.button("", func() -> void: action.emit(tool[0]))
		button.theme_type_variation = "ToolButton"
		button.custom_minimum_size = Vector2(66, TOOLBAR_HEIGHT)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.icon = UiKit.glyph(tool[2])
		button.text = tool[1]
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("h_separation", 0)
		_tools[tool[0]] = button
		_toolbar.add_child(button)
	_tools[&"threats"].toggle_mode = true
	add_child(_toolbar)
	_banner.add_theme_stylebox_override("panel", UiKit.patch("strip", 8))
	_banner.add_child(_banner_text)
	_banner.visible = false
	_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_banner_text.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_banner)
	_message_timer.one_shot = true
	_message_timer.timeout.connect(func() -> void: _write(_idle_message, Palette.MUTED))
	add_child(_message_timer)


## Arranges the screen for any aspect ratio from 16:9 upwards.
func arrange(area: Rect2) -> void:
	var left := area.position.x + (area.size.x - BOARD_SIZE) * 0.5
	# Taller screens leave room for the system gesture bar.
	var bar_y := area.end.y - TOOLBAR_HEIGHT - clampf((area.size.y - 640.0) * 0.12, 6.0, 18.0)
	_toolbar.position = Vector2(left + 6, bar_y)
	_toolbar.size = Vector2(BOARD_SIZE - 12, TOOLBAR_HEIGHT)
	var gap := 3.0
	var block := BOARD_SIZE + (PlayerPlate.SIZE.y + MESSAGE_HEIGHT + gap * 2.0) * 2.0
	var top := area.position.y + maxf(2.0, (bar_y - area.position.y - block) * 0.5)
	var plate_x := left + (BOARD_SIZE - PlayerPlate.SIZE.x) * 0.5
	var upper := 1 - _bottom_side
	_plates[upper].position = Vector2(plate_x, top)
	_messages[1].position = Vector2(left, top + PlayerPlate.SIZE.y + gap)
	var board_top := top + PlayerPlate.SIZE.y + MESSAGE_HEIGHT + gap * 2.0
	board_center = Vector2(left + BOARD_SIZE * 0.5, board_top + BOARD_SIZE * 0.5)
	_messages[0].position = Vector2(left, board_top + BOARD_SIZE + gap)
	_plates[_bottom_side].position = Vector2(plate_x, board_top + BOARD_SIZE + MESSAGE_HEIGHT + gap * 2.0)
	_plates[_bottom_side].rotation = 0.0
	_plates[upper].rotation = PI if _tabletop else 0.0
	_messages[1].rotation = PI if _tabletop else 0.0


func set_bottom(side: int, tabletop: bool) -> void:
	_bottom_side = side as Chess.Side
	_tabletop = tabletop


func show_match(game: MatchState) -> void:
	var state := game.current()
	for side in 2:
		var active := not game.is_over() and state.side == side
		var checked := active and game.engine.in_check(state, side)
		var headline := ""
		if game.is_over():
			headline = "wins" if game.winner == side else ("draw" if game.winner < 0 else "")
		elif checked:
			headline = "in check!"
		elif active:
			headline = "to move"
		_plates[side].show_state(active or game.winner == side, headline, _light_text(game, side), checked,
			game.lost_by(Chess.other(side)))
	_idle_message = ""
	if not game.moves.is_empty():
		var mover := Chess.side_of(game.last_move().piece)
		_idle_message = tr("%s played %s") % [Chess.side_name(mover), game.notations[-1]]
	_message_timer.stop()
	_write(_idle_message, Palette.MUTED)


func _light_text(game: MatchState, side: int) -> String:
	var state := game.current()
	var sq := state.radiant[side]
	if sq < 0:
		return ""
	var text := tr("%s %s spent") % [tr(Chess.TYPE_NAMES[absi(state.squares[sq])]), Chess.square_name(sq)]
	var count := game.engine.borrowers(state, side).size()
	return text + (tr(", lends to %d") % count if count > 0 else "")


## A line of feedback for the player to move.
func say(text: String, color := Palette.TEXT) -> void:
	_write(text, color)
	_message_timer.start(MESSAGE_SECONDS)


func clear_message() -> void:
	_message_timer.stop()
	_write(_idle_message, Palette.MUTED)


var _speaking_to := 0


func address(side: int) -> void:
	_speaking_to = 1 if _tabletop and side != _bottom_side else 0


func _write(text: String, color: Color) -> void:
	for i in 2:
		_messages[i].text = text if i == _speaking_to else ""
		_messages[i].add_theme_color_override("font_color", color)


func set_busy(busy: bool, can_undo: bool) -> void:
	_tools[&"undo"].disabled = busy or not can_undo
	_tools[&"threats"].disabled = busy


func threats_on() -> bool:
	return _tools[&"threats"].button_pressed


## Names the next player across the middle of the board.
func announce_turn(side: int) -> void:
	var speed := Settings.motion_scale()
	if speed == 0.0:
		return
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_text.text = tr("%s'S TURN") % Chess.side_name(side).to_upper()
	_banner_text.add_theme_color_override("font_color", Palette.glow(side))
	_banner.size = Vector2(200, 44)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.rotation = PI if _tabletop and side != _bottom_side else 0.0
	_banner.position = board_center - _banner.size * 0.5
	_banner.visible = true
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(1.0, 0.3)
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.08 * speed)
	_banner_tween.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.14 * speed) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(0.26 * speed)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.14 * speed)
	_banner_tween.tween_callback(_banner.hide)
