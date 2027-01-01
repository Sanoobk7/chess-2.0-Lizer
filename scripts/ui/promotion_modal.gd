class_name PromotionModal
extends Modal
## Picks the piece a pawn becomes.

signal chosen(type: int)


func _init(side: int) -> void:
	super("PROMOTE")
	var line := UiKit.row(6)
	for type in Chess.PROMOTIONS:
		var choice := UiKit.button("", func() -> void:
			close()
			chosen.emit(type))
		choice.icon = PieceLibrary.of(type).texture(side)
		choice.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice.custom_minimum_size = Vector2(68, 68)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(choice)
	body.add_child(line)
	body.add_child(UiKit.button("Cancel", close))
