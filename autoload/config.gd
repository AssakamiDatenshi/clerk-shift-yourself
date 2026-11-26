extends Node
## Game settings: defaults from data/settings.json, the player's choices on top of them in
## user://settings.json. Keys: language, quality, volume, muted, debug_panel.

signal changed(key: String)

const DEFAULTS := "res://data/settings.json"

var path := "user://settings.json"
var defaults: Dictionary = {}


func _ready() -> void:
	defaults = JSON.parse_string(FileAccess.get_file_as_string(DEFAULTS))


func _saved() -> Dictionary:
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			return parsed
	return {}


func get_value(key: String) -> Variant:
	return _saved().get(key, defaults.get(key))


## Remembers a choice of the player.
func set_value(key: String, value: Variant) -> void:
	var saved := _saved()
	saved[key] = value
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(saved, "  "))
	changed.emit(key)
