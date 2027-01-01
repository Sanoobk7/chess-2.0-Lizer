class_name MenuScreen
extends Screen
## Title screen.

var _column := UiKit.column(8)
var _language_button: Button


func _ready() -> void:
	Audio.play_music("menu")
	get_viewport().size_changed.connect(_layout)
	var logo := UiKit.row(10)
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.add_child(UiKit.image(load(UiKit.UI_DIR + "logo_chess.png")))
	logo.add_child(UiKit.image(load(UiKit.UI_DIR + "logo_two.png")))
	_column.add_child(logo)
	_column.add_child(UiKit.label("Familiar to look at. Unfamiliar to master.", Palette.MUTED, true))
	_column.add_child(_spacer(4))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.patch("panel", 3))
	frame.size_flags_horizontal = SIZE_SHRINK_CENTER
	frame.add_child(DemoBoard.new("6k1/5ppp/8/3rb3/8/2N2B2/5PPP/2R3K1 w - - 0 1 - -", Rect2i(0, 2, 8, 4),
		["c3e4", "e5d6", "?f3", "-", "f3e5", "d5e5"] as Array[String]))
	_column.add_child(frame)
	_column.add_child(_spacer(4))
	if MatchStorage.exists():
		_add_button("Resume match", func() -> void: navigate.emit(&"resume"), true)
		_add_button("New local match", func() -> void: navigate.emit(&"play"), false)
	else:
		_add_button("Play local PvP", func() -> void: navigate.emit(&"play"), true)
	_add_button("Rules", func() -> void: open(RulesModal.new()), false)
	var pair := UiKit.row(8)
	for entry: Array in [["Settings", SettingsModal], ["Credits", CreditsModal]]:
		var button := UiKit.button(entry[0], func() -> void: open(entry[1].new()))
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		pair.add_child(button)
	pair.custom_minimum_size.x = 264
	pair.size_flags_horizontal = SIZE_SHRINK_CENTER
	_column.add_child(pair)
	# The button names the other language in that language, so either reader finds it.
	_add_button("", func() -> void:
		var vietnamese := TranslationServer.get_locale() == "vi"
		Settings.set_value("language", Settings.Language.ENGLISH if vietnamese else Settings.Language.VIETNAMESE)
		_name_language_button(), false)
	_language_button = _column.get_child(-1)
	_name_language_button()
	Settings.changed.connect(_name_language_button)
	add_child(_column)
	_layout()


func _name_language_button() -> void:
	_language_button.text = "English" if TranslationServer.get_locale() == "vi" else "Tiếng Việt"


func _add_button(text: String, action: Callable, gold: bool) -> void:
	var button := UiKit.button(text, action, gold)
	button.custom_minimum_size.x = 264
	button.size_flags_horizontal = SIZE_SHRINK_CENTER
	_column.add_child(button)


func _spacer(height: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size.y = height
	return node


func _layout() -> void:
	var area := UiKit.safe_rect(self)
	_column.size = Vector2(360, 0)
	var height := _column.get_combined_minimum_size().y
	_column.position = area.position + Vector2((area.size.x - 360) * 0.5, maxf(8.0, (area.size.y - height) * 0.45))


func _on_back() -> void:
	get_tree().quit()
