extends Node
## Plays the real game through its real interface with synthetic touches.
## Run: godot --headless --path . --fixed-fps 60 res://tests/ui_tests.tscn
## Optional filter: append "-- <part of a test name>".

var checks := 0
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	for method in get_script().get_script_method_list():
		if not method.name.begins_with("test_") or (not arguments.is_empty() and not method.name.contains(arguments[0])):
			continue
		var driver := UiDriver.new(get_tree())
		var before := failures
		var checks_before := checks
		await driver.start({"motion": 0, "seating": 0, "privacy_screen": false, "undo_policy": 0, "show_moves": true})
		await call(method.name, driver)
		if checks == checks_before:
			failures += 1
			print("     made no checks, so it must have crashed")
		print("%s %s" % ["ok  " if failures == before else "FAIL", method.name])
		driver.main.queue_free()
		await driver.frames(2)
	MatchStorage.clear()
	print("\n%d UI checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 or checks == 0 else 0)


func equal(actual: Variant, expected: Variant, label: String) -> void:
	checks += 1
	if actual != expected:
		failures += 1
		print("     %s: expected %s, got %s" % [label, expected, actual])


func _play(driver: UiDriver, fen := BoardState.START) -> MatchScreen:
	if driver.match_screen() == null:
		await driver.press("Play local PvP")
		await driver.frames(4)
	var screen := driver.match_screen()
	if fen != BoardState.START:
		screen.game = MatchState.new(fen)
		screen._view.reset()
		screen._view.sync(screen.game.current(), null, screen.game.engine)
		screen._begin_turn()
	return screen


func test_taps_move_and_board_turns(driver: UiDriver) -> void:
	var screen := await _play(driver)
	await driver.move("e2e4")
	equal(screen.game.notations, ["e4"] as Array[String], "first move")
	equal(screen._view.geometry.is_flipped(), true, "board faces Luna")
	await driver.move("e7e5")
	await driver.move("g1f3")
	equal(screen.game.notations.size(), 3, "three moves through a turning board")


func test_drag_and_drop(driver: UiDriver) -> void:
	var screen := await _play(driver)
	var from := driver.where("g1")
	var to := driver.where("f3")
	driver.touch(from, true)
	await driver.frames(2)
	for i in 6:
		driver.slide(from.lerp(to, (i + 1) / 6.0))
		await driver.frames(1)
	driver.touch(to, false)
	await driver.settle()
	equal(screen.game.notations, ["Nf3"] as Array[String], "dragged knight")


func test_illegal_drag_returns_piece(driver: UiDriver) -> void:
	var screen := await _play(driver)
	driver.touch(driver.where("g1"), true)
	await driver.frames(2)
	driver.slide(driver.where("g5"))
	await driver.frames(2)
	driver.touch(driver.where("g5"), false)
	await driver.frames(20)
	equal(screen.game.moves.size(), 0, "nothing played")
	await driver.tap_square("g1")
	await driver.frames(20)
	equal(screen._view.piece_at(6).position, screen._view.geometry.center_of(6), "piece is home")


func test_hammering_the_screen_never_plays_twice(driver: UiDriver) -> void:
	var screen := await _play(driver)
	await driver.tap_square("e2")
	var target := driver.where("e4")
	for i in 12:
		driver.touch(target, true)
		driver.touch(target, false)
		await driver.frames(1)
	await driver.settle()
	equal(screen.game.moves.size(), 1, "one move only")


func test_spent_piece_is_refused_with_reason(driver: UiDriver) -> void:
	var screen := await _play(driver)
	await driver.move("g1f3")
	await driver.move("a7a6")
	await driver.tap_square("f3")
	equal(screen._selected, Chess.NO_SQUARE, "not selectable")
	equal(screen._hud._messages[0].text, "This Knight is spent. It rests this turn.", "reason shown")


func test_borrowed_move_through_the_interface(driver: UiDriver) -> void:
	var screen := await _play(driver, "7k/8/8/4p3/8/2R5/4N3/K7 w - - 0 1 - -")
	await driver.move("e2d4")
	await driver.move("h8g8")
	await driver.tap_square("c3")
	equal(screen._hud._messages[0].text, "Rook may also move like the Knight", "explained")
	await driver.tap_square("e4")
	await driver.settle()
	equal(screen.game.notations[-1], "R(N)e4", "played")


func test_promotion_choice_and_cancel(driver: UiDriver) -> void:
	var screen := await _play(driver, "8/P6k/8/8/8/8/8/K7 w - - 0 1 - -")
	await driver.tap_square("a7")
	await driver.tap_square("a8")
	await driver.frames(10)
	await driver.press("Cancel")
	equal(screen.game.moves.size(), 0, "cancelled")
	await driver.tap_square("a8")
	await driver.frames(10)
	var picker := screen._top_modal() as PromotionModal
	equal(picker != null, true, "picker reopens")
	picker.chosen.emit(Chess.Type.KNIGHT)
	picker.close()
	await driver.settle()
	equal(screen.game.notations[-1], "a8=N", "underpromoted")


func test_undo_needs_both_players(driver: UiDriver) -> void:
	var screen := await _play(driver)
	await driver.move("e2e4")
	await driver.press("Undo")
	await driver.frames(10)
	await driver.press("Sol agrees")
	equal(screen.game.moves.size(), 1, "one seal is not enough")
	await driver.press("Luna agrees")
	await driver.settle()
	equal(screen.game.moves.size(), 0, "taken back")
	equal(screen._view.geometry.is_flipped(), false, "board faces Sol again")
	await driver.move("d2d4")
	equal(screen.game.notations, ["d4"] as Array[String], "play continues")


func test_checkmate_rematch_and_exhaustion_message(driver: UiDriver) -> void:
	var screen := await _play(driver, "6k1/5ppp/8/3r4/8/8/5PPP/R5K1 w - - 0 1 - d5")
	await driver.move("a1a8")
	equal(screen.game.ending, MatchState.Ending.CHECKMATE, "mate")
	equal(screen.has_modal(), true, "result shown")
	await driver.frames(12)
	await driver.press("Rematch")
	await driver.settle()
	equal(screen.game.current().to_fen().split(" ")[1], "w", "fresh game")
	await driver.move("e2e4")
	equal(screen.game.moves.size(), 1, "rematch is playable")


func test_undo_after_checkmate_restores_the_king(driver: UiDriver) -> void:
	var screen := await _play(driver, "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1 - -")
	await driver.move("a1a8")
	await driver.frames(12)
	await driver.press("See the board")
	await driver.press("Undo")
	await driver.frames(12)
	await driver.press("Sol agrees")
	await driver.press("Luna agrees")
	await driver.settle()
	equal(screen.game.is_over(), false, "game continues")
	equal(screen._view.piece_at(62).rotation, 0.0, "king stands")
	await driver.move("a1a7")
	equal(screen.game.moves.size(), 1, "and can go on")


func test_draw_resign_and_back(driver: UiDriver) -> void:
	var screen := await _play(driver)
	screen.back()
	await driver.frames(10)
	await driver.press("Agree a draw")
	await driver.frames(10)
	await driver.press("Sol agrees")
	await driver.press("Luna agrees")
	await driver.frames(10)
	equal(screen.game.ending, MatchState.Ending.AGREEMENT, "draw agreed")
	await driver.press("Rematch")
	await driver.frames(4)
	await driver.press("Menu")
	await driver.frames(10)
	await driver.press("Sol resigns")
	await driver.frames(10)
	await driver.press("Resign")
	await driver.frames(10)
	equal(screen.game.winner, Chess.Side.LUNA, "Luna wins")


func test_save_and_resume(driver: UiDriver) -> void:
	await _play(driver)
	await driver.move("e2e4")
	await driver.move("c7c5")
	await driver.press("Menu")
	await driver.frames(10)
	await driver.press("Save and quit to menu")
	await driver.frames(4)
	await driver.press("Resume match")
	await driver.frames(4)
	equal(driver.match_screen().game.notations, ["e4", "c5"] as Array[String], "history restored")
	await driver.move("g1f3")
	equal(driver.match_screen().game.moves.size(), 3, "playable after resume")


func test_pass_screen_blocks_the_board(driver: UiDriver) -> void:
	Settings.set_value("privacy_screen", true)
	var screen := await _play(driver)
	await driver.tap_square("e2")
	await driver.tap_square("e4")
	for i in 90:
		if screen.has_modal():
			break
		await driver.frames(1)
	equal(screen._top_modal() is PassScreen, true, "cover is up")
	# Squares well away from the centred "I am Luna" button.
	await driver.tap(driver.where("a8"))
	await driver.tap(driver.where("h1"))
	equal(screen._selected, Chess.NO_SQUARE, "board ignores touches")
	screen.back()
	await driver.frames(4)
	equal(screen._top_modal() is PassScreen, true, "neither touches nor back remove it")
	equal(screen.game.moves.size(), 1, "no peeking moves")
	await driver.press("I am Luna")
	await driver.settle()
	await driver.tap_square("e7")
	await driver.tap_square("e5")
	equal(screen.game.moves.size(), 2, "Luna plays")


func test_tabletop_and_instant_motion(driver: UiDriver) -> void:
	Settings.set_value("seating", 1)
	Settings.set_value("motion", 2)
	var screen := await _play(driver)
	for code: String in ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5", "e1g1", "g8f6"]:
		await driver.move(code)
	equal(screen.game.moves.size(), 8, "eight instant moves")
	equal(screen._view.geometry.is_flipped(), false, "board never turns")
	equal(screen._view.piece_at(5).type, Chess.Type.ROOK, "castled rook shown on f1")


func test_settings_persist(driver: UiDriver) -> void:
	var store := Settings
	var path := "user://settings_test.cfg"
	store.set_value("music_volume", 0.25)
	store.save_to(path)
	store.set_value("music_volume", 0.6)
	store.load_from(path)
	equal(store.get_value("music_volume"), 0.25, "volume stored")
	store.set_value("music_volume", 0.6)
	DirAccess.remove_absolute(path)
	await driver.frames(1)


func test_whole_random_games_keep_view_and_rules_in_step(driver: UiDriver) -> void:
	Settings.set_value("motion", 2)
	var screen := await _play(driver)
	var generator := RandomNumberGenerator.new()
	generator.seed = 77
	for i in 120:
		if screen.game.is_over():
			break
		var legal := screen.game.engine.legal_moves(screen.game.current())
		var choice := legal[generator.randi() % legal.size()]
		screen._play(choice, false)
		await driver.settle()
		var state := screen.game.current()
		var matches := true
		for sq in 64:
			var sprite := screen._view.piece_at(sq)
			var shown := Chess.make_piece(sprite.side, sprite.type) if sprite != null else 0
			matches = matches and shown == state.squares[sq]
		equal(matches, true, "sprites equal position after %s" % choice.code())
	equal(screen.game.moves.size() > 60, true, "long game")


func _strings() -> Dictionary[String, String]:
	var table: Dictionary[String, String] = {}
	var file := FileAccess.open("res://data/strings.csv", FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() == 2:
			table[line[0]] = line[1]
	return table


func _placeholders(text: String) -> Array[String]:
	var found: Array[String] = []
	var pattern := RegEx.create_from_string("%[sd]")
	for hit in pattern.search_all(text):
		found.append(hit.get_string())
	return found


func test_translations_are_complete_and_drawable(driver: UiDriver) -> void:
	var table := _strings()
	equal(table.size() > 100, true, "table loaded")
	for key in table:
		equal(_placeholders(table[key]), _placeholders(key), "placeholders of '%s'" % key)
		equal(table[key].strip_edges() != "", true, "translation of '%s'" % key)
		for character in key + table[key]:
			if character != "\n" and not (UiKit.BODY.has_char(character.unicode_at(0)) and UiKit.TITLE.has_char(character.unicode_at(0))):
				equal(character, "a drawable character", "glyph used in '%s'" % key)
	await driver.frames(1)


## Any visible label or button whose text is still an English key.
func _untranslated(node: Node, table: Dictionary[String, String]) -> Array[String]:
	var found: Array[String] = []
	for child in node.get_children():
		if (child is Label or child is Button) and child.is_visible_in_tree():
			var shown: String = child.atr(child.text)
			if table.has(shown) and table[shown] != shown:
				found.append(shown)
			elif not table.has(child.text):
				for word: String in [" the ", " is ", "played", "spent", "turn", " wins"]:
					if (" " + shown.to_lower() + " ").contains(word):
						found.append(shown)
		found.append_array(_untranslated(child, table))
	return found


func _check_screen(driver: UiDriver, table: Dictionary[String, String], label: String) -> void:
	await driver.frames(3)
	equal(_untranslated(driver.main, table), [] as Array[String], "English left on " + label)
	for panel: PanelContainer in driver.main.find_children("*", "PanelContainer", true, false):
		if panel.is_visible_in_tree():
			equal(panel.size.x <= 360.0 and panel.size.y <= 640.0, true, "%s fits a small phone, size %s" % [label, panel.size])


func test_every_screen_in_vietnamese(driver: UiDriver) -> void:
	var table := _strings()
	Settings.set_value("language", Settings.Language.VIETNAMESE)
	await _check_screen(driver, table, "menu")
	var menu := driver.main._screen as Screen
	for modal: Modal in [SettingsModal.new(), CreditsModal.new(), RulesModal.new()]:
		menu.open(modal)
		await _check_screen(driver, table, str(modal.get_script().get_global_name()))
		if modal is RulesModal:
			for page in 4:
				modal._turn(1)
				await _check_screen(driver, table, "rules page %d" % (page + 2))
		modal.close()
	await driver.press("Play local PvP")
	await driver.frames(3)
	var screen := await _play(driver, "6k1/5ppp/2p5/3r4/2b5/2P2P2/1P3P1P/R4NK1 w - - 0 24 f1 d5")
	await driver.tap_square("f1")
	await _check_screen(driver, table, "refusal")
	equal(screen._hud._messages[0].text, "Mã này kiệt sức, phải nghỉ lượt này.", "refusal in Vietnamese")
	for action: StringName in [&"moves", &"menu"]:
		screen._on_action(action)
		await _check_screen(driver, table, action)
		screen._top_modal().close()
	for opener: Callable in [screen._offer_draw, screen._confirm_resign, screen._confirm_restart]:
		opener.call()
		await _check_screen(driver, table, opener.get_method())
		screen._top_modal().close()
	screen.open(PassScreen.new(Chess.Side.LUNA))
	await _check_screen(driver, table, "pass screen")
	screen._top_modal().close()
	await driver.move("a1a8")
	await _check_screen(driver, table, "checkmate")
	Settings.set_value("language", Settings.Language.ENGLISH)


func test_language_button_switches_at_once(driver: UiDriver) -> void:
	await driver.press("Tiếng Việt")
	equal(TranslationServer.get_locale(), "vi", "Vietnamese")
	await driver.press("English")
	equal(TranslationServer.get_locale(), "en", "English again")
