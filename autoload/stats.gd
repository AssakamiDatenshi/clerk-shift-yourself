extends Node
## Run statistics. They survive failures and new games.

var path := "user://stats.json"
var data: Dictionary = {}


func _ready() -> void:
	load_stats()


func defaults() -> Dictionary:
	return {"runs": 0, "finals": 0, "fired": 0, "demotions": 0, "best_level": 0,
		"days": 0, "tasks": 0, "kills": 0, "history": []}


func load_stats() -> void:
	data = defaults()
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			data.merge(parsed, true)


func save_stats() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))


func run_started() -> void:
	data["runs"] = int(data["runs"]) + 1
	save_stats()


func reached_level(level: int) -> void:
	data["best_level"] = maxi(int(data["best_level"]), level)
	save_stats()


func demoted() -> void:
	data["demotions"] = int(data["demotions"]) + 1
	save_stats()


## result: "fired", "final" or "abandoned"
func run_ended(run: Dictionary, result: String) -> void:
	if run.is_empty():
		return
	if result == "fired":
		data["fired"] = int(data["fired"]) + 1
	elif result == "final":
		data["finals"] = int(data["finals"]) + 1
	data["days"] = int(data["days"]) + int(run["day"])
	data["tasks"] = int(data["tasks"]) + int(run["counters"]["tasks"])
	data["kills"] = int(data["kills"]) + int(run["counters"]["kills"])
	var history: Array = data["history"]
	history.push_front({"name": run["name"], "level": run["level"], "days": run["day"], "result": result})
	if history.size() > 5:
		history.resize(5)
	save_stats()
