extends Node
## Game settings: defaults from data/settings.json, the player's choices on top of them in
## user://settings.json.
## Keys: language, quality, volume, music_volume, muted, fullscreen, debug_panel, blood, hints_done.

signal changed(key: String)

const DEFAULTS := "res://data/settings.json"

var path := "user://settings.json"
var defaults: Dictionary = {}


func _ready() -> void:
	defaults = JSON.parse_string(FileAccess.get_file_as_string(DEFAULTS))
	if get_value("fullscreen"):
		_apply_window.call_deferred()


func _saved() -> Dictionary:
	var parser := JSON.new()
	if FileAccess.file_exists(path) and parser.parse(FileAccess.get_file_as_string(path)) == OK \
			and parser.data is Dictionary:
		return parser.data
	return {}


## A damaged or impossible choice of the player gives the default.
func get_value(key: String) -> Variant:
	var fallback: Variant = defaults.get(key)
	var value: Variant = _saved().get(key, fallback)
	if fallback is float or fallback is int:
		if not (value is float or value is int):
			return fallback
	elif typeof(value) != typeof(fallback):
		value = fallback
	if key == "volume" or key == "music_volume":
		return clampi(int(value), 0, 100)
	if key == "language" and not _saved().has(key):
		return first_language()
	if key == "language" and not FileAccess.file_exists("res://data/texts_%s.json" % value):
		return fallback
	# a copy: changing a returned list must not change the default
	return value.duplicate() if value is Array else value


## The language of a first start, before the player has chosen one: English on every system
## and in the browser (the game is played by the jam's international judges); Russian is one
## switch away in Settings of the main menu.
static func first_language() -> String:
	return "en"


## Remembers a choice of the player.
func set_value(key: String, value: Variant) -> void:
	var saved := _saved()
	saved[key] = value
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(saved, "  "))
		file.close()  # whoever reacts to the change reads the file again
	if key == "fullscreen":
		_apply_window()
	changed.emit(key)


func _apply_window() -> void:
	get_window().mode = Window.MODE_FULLSCREEN if get_value("fullscreen") else Window.MODE_WINDOWED
