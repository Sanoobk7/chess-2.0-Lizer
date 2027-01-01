class_name UiDriver
extends RefCounted
## Drives the running game with synthetic touches, for UI tests and captures.

var tree: SceneTree
var main: Control


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree


func start(settings := {}) -> void:
	OS.low_processor_usage_mode = false
	var store := tree.root.get_node("Settings")
	store.persistent = false
	store._values = store.DEFAULTS.duplicate()
	store._values["language"] = store.Language.ENGLISH
	MatchStorage.path = "user://test_match.json"
	store._values.merge({"seen_rules": true}, true)
	store._values.merge(settings, true)
	store.apply_language()
	MatchStorage.clear()
	main = load("res://scenes/main/main.tscn").instantiate()
	tree.root.add_child(main)
	await frames(4)


func frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func match_screen() -> MatchScreen:
	return main._screen as MatchScreen


func view() -> BoardView:
	return match_screen()._view


func touch(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = tree.root.get_screen_transform() * at
	event.global_position = event.position
	tree.root.push_input(event)


func slide(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = tree.root.get_screen_transform() * to
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	tree.root.push_input(event)


func tap(at: Vector2) -> void:
	touch(at, true)
	await frames(2)
	touch(at, false)
	await frames(2)


func where(square: String) -> Vector2:
	var board := view()
	return board.to_global(board.geometry.center_of(Chess.parse_square(square)))


func tap_square(square: String) -> void:
	await tap(where(square))


## Waits until the board accepts input again (or the game has ended).
func settle(limit := 600) -> void:
	for i in limit:
		if match_screen()._input.enabled or match_screen().has_modal():
			break
		await tree.process_frame
	await frames(3)


func move(code: String) -> void:
	await tap_square(code.substr(0, 2))
	await tap_square(code.substr(2, 2))
	await settle()


func find_button(text: String, node: Node = null) -> Button:
	if node == null:
		node = main
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Button and child.text == text and child.is_visible_in_tree():
			return child
		var found := find_button(text, child)
		if found != null:
			return found
	return null


func press(text: String) -> void:
	var button := find_button(text)
	assert(button != null, "no button " + text)
	await tap(button.get_global_rect().get_center())


func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(path)
