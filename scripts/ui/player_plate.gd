class_name PlayerPlate
extends PanelContainer
## One player's name, status and captures.

const SIZE := Vector2(348, 46)

var _side := 0
var _name := UiKit.label("")
var _status := UiKit.label("", Palette.MUTED)
var _captures := Control.new()
var _lost: Array[int] = []


func setup(side: int) -> void:
	_side = side
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.patch("plate_sol" if side == Chess.Side.SOL else "plate_luna", 5))
	var line := UiKit.row(8)
	var emblem := UiKit.image(UiKit.emblem(side))
	emblem.custom_minimum_size = Vector2(28, 0)
	line.add_child(emblem)
	var texts := UiKit.column(-4)
	texts.size_flags_horizontal = SIZE_EXPAND_FILL
	texts.size_flags_vertical = SIZE_SHRINK_CENTER
	_name.text = Chess.side_name(side).to_upper()
	_name.add_theme_color_override("font_color", Palette.pale(side))
	texts.add_child(_name)
	texts.add_child(_status)
	line.add_child(texts)
	_captures.custom_minimum_size = Vector2(92, 28)
	_captures.size_flags_vertical = SIZE_SHRINK_CENTER
	_captures.draw.connect(_draw_captures)
	line.add_child(_captures)
	add_child(line)
	for child: Control in [line, texts, _captures]:
		child.mouse_filter = MOUSE_FILTER_IGNORE


func show_state(active: bool, headline: String, detail: String, alert: bool, captured: Array[int]) -> void:
	modulate = Color.WHITE if active else Color(0.76, 0.76, 0.80)
	_name.text = Chess.side_name(_side).to_upper() + ("  " + tr(headline) if headline != "" else "")
	_name.add_theme_color_override("font_color", Color("ff9a86") if alert else Palette.pale(_side))
	_status.text = detail
	_status.visible = detail != ""
	_lost = captured
	_captures.queue_redraw()


func _draw_captures() -> void:
	var tint := Palette.pale(Chess.other(_side))
	for i in _lost.size():
		var at := Vector2(80 - (i % 8) * 11, (i / 8) * 14)
		_captures.draw_texture(PieceLibrary.of(_lost[i]).glyph, at, tint)
