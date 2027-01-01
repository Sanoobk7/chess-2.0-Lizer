class_name SettingsModal
extends Modal
## All preferences. Each row is one large touch target that cycles its value.

const ROWS: Array[Array] = [
	["language", "Language", ["Automatic", "English", "Tiếng Việt"]],
	["motion", "Motion", ["Full", "Brisk", "Instant"]],
	["reduced_effects", "Visual effects", ["Full", "Reduced"]],
	["seating", "Seating", ["Pass phone", "Across table"]],
	["privacy_screen", "Pass screen", ["Off", "On"]],
	["undo_policy", "Take back", ["Both agree", "Free", "Off"]],
	["show_moves", "Move hints", ["Off", "On"]],
	["show_coordinates", "Coordinates", ["Off", "On"]],
	["vibration", "Vibration", ["Off", "On"]],
]


func _init() -> void:
	super("SETTINGS")
	body.add_theme_constant_override("separation", 3)
	_add_volume("Music", "music_volume")
	_add_volume("Sound effects", "sfx_volume")
	for entry in ROWS:
		_add_choice(entry[0], entry[1], entry[2])
	body.add_child(UiKit.button("Done", close, true))


func _add_volume(title: String, key: String) -> void:
	var line := UiKit.row(8)
	var caption := UiKit.label(title)
	caption.custom_minimum_size.x = 104
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.get_value(key)
	slider.custom_minimum_size = Vector2(0, 42)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(value: float) -> void: Settings.set_value(key, value))
	if key == "sfx_volume":
		slider.drag_ended.connect(func(_changed: bool) -> void: Audio.play("move_1"))
	line.add_child(caption)
	line.add_child(slider)
	body.add_child(line)


func _add_choice(key: String, title: String, options: Array) -> void:
	var value := UiKit.label("", Palette.GOLD)
	var refresh := func() -> void: value.text = options[int(Settings.get_value(key))]
	var advance := func() -> void:
		var next := (int(Settings.get_value(key)) + 1) % options.size()
		Settings.set_value(key, next == 1 if Settings.get_value(key) is bool else next)
		refresh.call()
	var button := UiKit.button("", advance)
	button.custom_minimum_size.y = 42
	var line := UiKit.row(8)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 12
	line.offset_right = -12
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := UiKit.label(title)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(caption)
	line.add_child(value)
	button.add_child(line)
	body.add_child(button)
	refresh.call()
