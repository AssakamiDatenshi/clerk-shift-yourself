extends Node
## All game texts come from data/texts_<language>.json.

var language := "en"     # "en" or "ru", chosen in the settings (data/settings.json)
var data: Dictionary = {}


func _ready() -> void:
	load_language(str(Config.get_value("language")))


func load_language(code: String) -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/texts_%s.json" % code))
	if parsed is Dictionary:
		data = parsed
		language = code
	else:
		push_error("data/texts_%s.json is broken" % code)


## Switches the language and remembers it.
func set_language(code: String) -> void:
	load_language(code)
	Config.set_value("language", code)


## Raw value by dotted key ("menu.title"). Returns the key itself if it is missing.
func raw(key: String) -> Variant:
	var node: Variant = data
	for part in key.split("."):
		if node is Dictionary and node.has(part):
			node = node[part]
		else:
			push_error("Missing text: " + key)
			return key
	return node


## Text by key with {placeholders} replaced from args.
func t(key: String, args: Dictionary = {}) -> String:
	return str(raw(key)).format(args)
