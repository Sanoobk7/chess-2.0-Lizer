class_name UiKit
extends RefCounted
## Builds the shared Theme and the handful of widgets every screen uses.

const BODY := preload("res://assets/fonts/body.ttf")
const TITLE := preload("res://assets/fonts/title.ttf")
const BODY_SIZE := 16
const TITLE_SIZE := 27
## The base width of 360 maps to the narrowest common phone (360dp), so this is
## at least Android's recommended 48dp everywhere.
const TOUCH := 48.0
const UI_DIR := "res://assets/sprites/ui/"

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = BODY
	_theme.default_font_size = BODY_SIZE
	_theme.set_color("font_color", "Label", Palette.TEXT)
	_button_style("Button", "button", "button_pressed", Palette.TEXT)
	_theme.set_type_variation("GoldButton", "Button")
	_button_style("GoldButton", "button_gold", "button_gold_pressed", Palette.SOL_PALE)
	_theme.set_type_variation("ToolButton", "Button")
	_button_style("ToolButton", "button", "button_pressed", Palette.TEXT, 4)
	_theme.set_stylebox("panel", "PanelContainer", patch("panel", 14))
	_theme.set_stylebox("slider", "HSlider", patch("track", 4, 5))
	_theme.set_stylebox("grabber_area", "HSlider", patch("knob", 4, 5))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", patch("knob", 4, 5))
	for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_theme.set_icon(icon, "HSlider", load(UI_DIR + "button_gold.png"))
	_theme.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	return _theme


static func _button_style(type: String, normal: String, held: String, font: Color, padding := 8) -> void:
	for state: String in ["normal", "hover"]:
		_theme.set_stylebox(state, type, patch(normal, padding))
	for state: String in ["pressed", "hover_pressed"]:
		_theme.set_stylebox(state, type, patch(held, padding))
	_theme.set_stylebox("disabled", type, patch("button_disabled", padding))
	_theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	for color: String in ["font_color", "font_hover_color", "font_focus_color"]:
		_theme.set_color(color, type, font)
	for color: String in ["font_pressed_color", "font_hover_pressed_color"]:
		_theme.set_color(color, type, Palette.GOLD)
	_theme.set_color("font_disabled_color", type, Color("6a6380"))
	_theme.set_color("icon_disabled_color", type, Color("6a6380"))


static func patch(name: String, padding: int, margin := 8) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(UI_DIR + name + ".png")
	style.set_texture_margin_all(margin)
	style.set_content_margin_all(padding)
	return style


static func glyph(name: String) -> Texture2D:
	return load(UI_DIR + "glyph_" + name + ".png")


static func emblem(side: int) -> Texture2D:
	return load(UI_DIR + ("emblem_sol.png" if side == Chess.Side.SOL else "emblem_luna.png"))


static func label(text: String, color := Palette.TEXT, centered := false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node


static func paragraph(text: String, color := Palette.TEXT) -> Label:
	var node := label(text, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_constant_override("line_spacing", 1)
	return node


static func heading(text: String, color := Palette.GOLD) -> Label:
	var node := label(text, color, true)
	node.add_theme_font_override("font", TITLE)
	node.add_theme_font_size_override("font_size", TITLE_SIZE)
	return node


static func button(text: String, action: Callable, gold := false) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, TOUCH)
	node.focus_mode = Control.FOCUS_NONE
	if gold:
		node.theme_type_variation = "GoldButton"
	node.pressed.connect(Audio.play.bind("button"))
	node.pressed.connect(action)
	return node


static func image(texture: Texture2D, tint := Color.WHITE) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.modulate = tint
	node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func column(separation: int) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func row(separation: int) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


## Screen area free of notches and system bars, in canvas units.
static func safe_rect(control: Control) -> Rect2:
	var full := Rect2(Vector2.ZERO, control.get_viewport_rect().size)
	if not OS.has_feature("mobile"):
		return full
	var window := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if window.x <= 0 or safe.size.x <= 0:
		return full
	var ratio := full.size / window
	return Rect2(Vector2(safe.position) * ratio, Vector2(safe.size) * ratio).intersection(full)
