class_name Screen
extends Control
## A full-screen page that can stack modals.

signal navigate(target: StringName)

var _modals := CanvasLayer.new()


func _enter_tree() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	theme = UiKit.theme()
	if _modals.get_parent() == null:
		_modals.layer = 5
		add_child(_modals)


func open(modal: Modal) -> Modal:
	modal.theme = UiKit.theme()
	_modals.add_child(modal)
	return modal


func has_modal() -> bool:
	return _top_modal() != null


func _top_modal() -> Modal:
	for i in range(_modals.get_child_count() - 1, -1, -1):
		if not _modals.get_child(i).is_queued_for_deletion():
			return _modals.get_child(i)
	return null


## Android back gesture: the topmost thing closes first.
func back() -> void:
	var modal := _top_modal()
	if modal != null:
		modal.back()
	else:
		_on_back()


func _on_back() -> void:
	pass
