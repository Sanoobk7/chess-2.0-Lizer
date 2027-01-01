class_name Modal
extends Control
## Base for every panel that covers a screen. Blocks input beneath it and
## closes itself when dismissed.

signal closed

var body := UiKit.column(8)
var panel := PanelContainer.new()
## When false the back gesture and outside taps do nothing.
var dismissable := true
var _closing := false
var _content := CenterContainer.new()


func _init(title := "") -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.05, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.resized.connect(func() -> void: _content.pivot_offset = _content.size * 0.5)
	add_child(_content)
	panel.custom_minimum_size = Vector2(328, 0)
	_content.add_child(panel)
	panel.add_child(body)
	if title != "":
		body.add_child(UiKit.heading(title))


func _ready() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)


func _gui_input(event: InputEvent) -> void:
	if dismissable and event is InputEventMouseButton and event.pressed:
		close()


## Turns the panel towards the player on the far side of the table.
func face_across(enabled: bool) -> void:
	_content.rotation = PI if enabled else 0.0


func close() -> void:
	if _closing:
		return
	_closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()
	queue_free()


## Android back gesture.
func back() -> void:
	if dismissable:
		close()
