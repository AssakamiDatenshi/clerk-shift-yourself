extends Node
## All game texts come from data/texts_<language>.json.

const LANGUAGE := "ru"  # "ru" or "en"

var data: Dictionary = {}


func _ready() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/texts_%s.json" % LANGUAGE))
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("data/texts_%s.json is broken" % LANGUAGE)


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
