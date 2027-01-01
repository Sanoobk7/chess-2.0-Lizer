class_name PassScreen
extends Modal
## Opaque cover shown between turns when the pass screen is switched on.


func _init(side: int) -> void:
	super()
	dismissable = false
	var cover := ColorRect.new()
	cover.color = Palette.INK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	move_child(cover, 0)
	var emblem := UiKit.image(UiKit.emblem(side))
	emblem.custom_minimum_size = Vector2(0, 40)
	body.add_child(emblem)
	body.add_child(UiKit.heading(tr("PASS TO %s") % Chess.side_name(side).to_upper(), Palette.glow(side)))
	body.add_child(UiKit.label("Ready when you are.", Palette.MUTED, true))
	var ready_button := UiKit.button(tr("I am %s") % Chess.side_name(side), close, true)
	ready_button.custom_minimum_size.y = 56
	body.add_child(ready_button)


func _ready() -> void:
	# The cover must be solid from its very first frame.
	modulate.a = 1.0
