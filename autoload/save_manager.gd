extends Node
## The run is saved every morning, together with the letter from the boss if one came, so
## quitting cannot make a letter come or go. A failed run is deleted.

var path := "user://run.json"


## Is there a run to continue? A damaged file does not count.
func has_save() -> bool:
	return not _read().is_empty()


func save_run() -> void:
	_write(GameState.run)


func load_run() -> bool:
	var saved := _read()
	if saved.is_empty():
		return false
	GameState.run = GameState.repaired(_ints(saved))
	# the morning news were saved in another language
	if GameState.run.get("news_language", Texts.language) != Texts.language \
			and not (GameState.run["news"].is_empty() and GameState.run.get("news_data", []).is_empty()):
		GameState.write_news()
	return true


## A warning given in the evening must survive quitting before the next morning:
## it is written into the saved morning right away.
func record_warnings(count: int) -> void:
	_record({"warnings": count}, ["morning.warnings", {"n": count, "max": Balance.MAX_WARNINGS}])


## The same for what the last warning brings: the new position, its reputation and the
## clean record go into the saved morning.
func record_penalty(changes: Dictionary, news: Array) -> void:
	_record(changes, news)


## Changes the saved morning: the given fields, and its line about warnings is replaced.
func _record(changes: Dictionary, line: Array) -> void:
	var saved := _read()
	if saved.is_empty():
		return
	saved.merge(changes.duplicate(true), true)
	var news: Variant = saved.get("news_data")
	var kept: Array = []
	if news is Array:
		kept = news.filter(func(item): return not (item is Array and not item.is_empty() \
			and (str(item[0]) == "morning.warnings" or str(item[0]).begins_with("morning.penalty_"))))
	kept.append(line)
	saved["news_data"] = kept
	saved["news_language"] = ""   # the lines are written again on loading
	_write(saved)


func delete_run() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## The saved run as stored, or an empty dictionary if there is none or it is damaged.
func _read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = parser.data
	return data if data is Dictionary and data.get("name") is String else {}


func _write(data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))
	else:
		push_warning("Could not write %s: %s" % [path, error_string(FileAccess.get_open_error())])


## JSON turns every number into float; turn whole numbers back into int.
func _ints(value: Variant) -> Variant:
	if value is Dictionary:
		for key in value:
			value[key] = _ints(value[key])
	elif value is Array:
		for i in value.size():
			value[i] = _ints(value[i])
	elif value is float and value == floorf(value):
		return int(value)
	return value
