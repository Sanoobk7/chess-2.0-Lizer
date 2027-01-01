extends Node
## User preferences, persisted to user://settings.cfg. Autoloaded as "Settings".

signal changed

enum Motion { FULL, BRISK, MINIMAL }
enum Seating { PASS, TABLETOP }
enum Language { AUTOMATIC, ENGLISH, VIETNAMESE }
enum UndoPolicy { BOTH_AGREE, FREE, OFF }

const PATH := "user://settings.cfg"
const SECTION := "settings"
const DEFAULTS := {
	"language": Language.AUTOMATIC,
	"music_volume": 0.6,
	"sfx_volume": 0.9,
	"motion": Motion.FULL,
	"reduced_effects": false,
	"show_coordinates": true,
	"show_moves": true,
	"privacy_screen": false,
	"seating": Seating.PASS,
	"undo_policy": UndoPolicy.BOTH_AGREE,
	"vibration": true,
	"seen_rules": false,
}

## Off during automated tests so they never touch the player's preferences.
var persistent := true

var _values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	load_from(PATH)
	apply_language()


func get_value(key: String) -> Variant:
	return _values[key]


func set_value(key: String, value: Variant) -> void:
	if _values[key] == value:
		return
	_values[key] = value
	if persistent:
		save_to(PATH)
	if key == "language":
		apply_language()
	changed.emit()


func apply_language() -> void:
	match int(_values["language"]):
		Language.ENGLISH:
			TranslationServer.set_locale("en")
		Language.VIETNAMESE:
			TranslationServer.set_locale("vi")
		_:
			TranslationServer.set_locale("vi" if OS.get_locale_language() == "vi" else "en")


func is_on(key: String) -> bool:
	return _values[key]


## Multiplier for animation durations; 0 means "skip".
func motion_scale() -> float:
	return [1.0, 0.6, 0.0][_values["motion"]]


func effects_enabled() -> bool:
	return not _values["reduced_effects"]


func vibrate(milliseconds: int) -> void:
	if _values["vibration"]:
		Input.vibrate_handheld(milliseconds)


func save_to(path: String) -> void:
	var file := ConfigFile.new()
	for key: String in _values:
		file.set_value(SECTION, key, _values[key])
	file.save(path)


## Loads known keys only, and only when the stored type matches the default.
func load_from(path: String) -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for key: String in DEFAULTS:
		var value: Variant = file.get_value(SECTION, key, DEFAULTS[key])
		if typeof(value) == typeof(DEFAULTS[key]):
			_values[key] = value
	_values["language"] = clampi(_values["language"], 0, 2)
	_values["motion"] = clampi(_values["motion"], 0, 2)
	_values["seating"] = clampi(_values["seating"], 0, 1)
	_values["undo_policy"] = clampi(_values["undo_policy"], 0, 2)
