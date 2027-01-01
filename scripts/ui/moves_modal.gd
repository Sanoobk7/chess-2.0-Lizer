class_name MovesModal
extends Modal
## The full score sheet.


func _init(notations: Array[String]) -> void:
	super("MOVES")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := UiKit.column(2)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(rows)
	if notations.is_empty():
		rows.add_child(UiKit.label("No moves yet.", Palette.MUTED))
	for i in range(0, notations.size(), 2):
		var line := UiKit.row(6)
		line.add_child(_cell("%d." % (i / 2 + 1), 40, Palette.MUTED))
		line.add_child(_cell(notations[i], 120, Palette.SOL_PALE))
		line.add_child(_cell(notations[i + 1] if i + 1 < notations.size() else "", 120, Palette.LUNA_PALE))
		rows.add_child(line)
	body.add_child(scroll)
	body.add_child(UiKit.button("Done", close, true))
	scroll.get_v_scroll_bar().changed.connect(func() -> void:
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value))


static func _cell(text: String, width: float, color: Color) -> Label:
	var cell := UiKit.label(text, color)
	cell.custom_minimum_size.x = width
	return cell
