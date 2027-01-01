extends Control
## Application root: background plus one active screen.

const MENU := preload("res://scenes/menu/menu.tscn")
const MATCH := preload("res://scenes/gameplay/match.tscn")

var _screen: Screen


func _ready() -> void:
	_show(MENU.instantiate())


func _on_navigate(target: StringName) -> void:
	match target:
		&"menu":
			_show(MENU.instantiate())
		&"play":
			MatchStorage.clear()
			_show(MATCH.instantiate())
		&"resume":
			var next: MatchScreen = MATCH.instantiate()
			var saved := MatchStorage.restore()
			if saved != null:
				next.game = saved
			_show(next)


func _show(screen: Screen) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = screen
	_screen.navigate.connect(_on_navigate)
	add_child(_screen)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _screen != null:
		_screen.back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_screen.back()
