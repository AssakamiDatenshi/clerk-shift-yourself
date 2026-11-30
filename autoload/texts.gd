extends Node
## All game texts come from data/texts_<language>.json.

const PARTS := "res://data/text_parts/"
const Difficulty := preload("res://scripts/difficulty.gd")

var language := "ru"     # "ru" or "en", chosen in the settings (data/settings.json)
var data: Dictionary = {}


func _ready() -> void:
	load_language(str(Config.get_value("language")))


func load_language(code: String) -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/texts_%s.json" % code))
	if parsed is Dictionary:
		data = parsed
		language = code
		# texts of single areas lie in separate files and are laid over the main one
		for file in DirAccess.get_files_at(PARTS):
			if file.ends_with("_%s.json" % code):
				var part = JSON.parse_string(FileAccess.get_file_as_string(PARTS + file))
				if part is Dictionary:
					_merge(data, part)
				else:
					push_error(PARTS + file + " is broken")
		# the window title follows the language; config/name stays "Clerk" so user:// keeps its folder
		if is_inside_tree():
			get_tree().root.title = t("common.window_title")
	else:
		push_error("data/texts_%s.json is broken" % code)


func _merge(into: Dictionary, from: Dictionary) -> void:
	for key in from:
		if into.get(key) is Dictionary and from[key] is Dictionary:
			_merge(into[key], from[key])
		else:
			into[key] = from[key]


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


## Balance numbers every text may mention, so that they are never typed into the texts.
func balance_args() -> Dictionary:
	return {
		"card_max": Balance.CARD_MAX,
		"suspicion_max": Balance.SUSPICION_MAX,
		"bonus_cost": -int(Balance.DECISIONS["bonus"]["money"]),
		"boss_tasks": Balance.BOSS_TASKS,
		"assistant_wage": Difficulty.price(Balance.ASSISTANT_WAGE),
	}


## Text by key with {placeholders} replaced from args and from balance_args().
func t(key: String, args: Dictionary = {}) -> String:
	return str(raw(key)).format(args.merged(balance_args()))
