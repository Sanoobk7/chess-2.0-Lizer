class_name ChoiceModal
extends Modal
## A question with a column of answers. Each option is [text, callable, gold?].


func _init(title: String, message: String, options: Array[Array]) -> void:
	super(title)
	if message != "":
		var text := UiKit.paragraph(message)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(text)
	for option in options:
		var action: Callable = option[1]
		var gold: bool = option.size() > 2 and option[2]
		body.add_child(UiKit.button(option[0], func() -> void:
			close()
			if action.is_valid():
				action.call(), gold))
