extends Node
## The run is saved every morning. A failed run is deleted.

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
			and not GameState.run["news"].is_empty():
		GameState.write_news()
	return true


## A warning given in the evening must survive quitting before the next morning:
## it is written into the saved morning right away.
func record_warnings(count: int) -> void:
	var saved := _read()
	if not saved.is_empty():
		saved["warnings"] = count
		_write(saved)


## The same for the roulette of fate: once suspicion is at its limit, quitting in the middle
## of the day or of the night must not bring back a morning without it.
func record_roulette() -> void:
	var saved := _read()
	if not saved.is_empty():
		saved["roulette"] = true
		saved["suspicion"] = Balance.SUSPICION_MAX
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
