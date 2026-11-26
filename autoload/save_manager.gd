extends Node
## The run is saved every morning. A failed run is deleted.

var path := "user://run.json"


func has_save() -> bool:
	return FileAccess.file_exists(path)


func save_run() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(GameState.run, "  "))


func load_run() -> bool:
	if not has_save():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary and parsed.has("name") and parsed.has("counters")):
		return false
	GameState.run = _ints(parsed)
	return true


## A warning given in the evening must survive quitting before the next morning:
## it is written into the saved morning right away.
func record_warnings(count: int) -> void:
	if not has_save():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		parsed["warnings"] = count
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(parsed, "  "))


func delete_run() -> void:
	if has_save():
		DirAccess.remove_absolute(path)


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
