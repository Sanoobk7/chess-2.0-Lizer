class_name AgreementModal
extends Modal
## Something that needs both players: each presses their own seal.

signal agreed

var _seals: Array[Button] = []
var _given: Array[bool] = [false, false]


func _init(title: String, message: String) -> void:
	super(title)
	var text := UiKit.paragraph(message)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(text)
	var line := UiKit.row(8)
	for side in 2:
		var seal := UiKit.button(tr("%s agrees") % Chess.side_name(side), _give.bind(side))
		seal.icon = UiKit.emblem(side)
		seal.custom_minimum_size = Vector2(0, 64)
		seal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_seals.append(seal)
		line.add_child(seal)
	body.add_child(line)
	body.add_child(UiKit.button("Cancel", close))


func _give(side: int) -> void:
	_given[side] = true
	_seals[side].disabled = true
	_seals[side].text = "Agreed"
	if _given[0] and _given[1]:
		close()
		agreed.emit()
