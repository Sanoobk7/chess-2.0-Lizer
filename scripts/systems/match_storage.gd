class_name MatchStorage
extends RefCounted
## Keeps the running match on disk so a phone call never costs a game.

static var path := "user://match.json"


static func store(game: MatchState) -> void:
	if game.is_over() or game.moves.is_empty():
		clear()
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(game.to_dictionary()))


static func exists() -> bool:
	return FileAccess.file_exists(path)


## The saved match, or null if there is none or it does not replay cleanly.
static func restore() -> MatchState:
	if not exists():
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var game := MatchState.from_dictionary(data) if data is Dictionary else null
	if game == null:
		clear()
	return game


static func clear() -> void:
	if exists():
		DirAccess.remove_absolute(path)
