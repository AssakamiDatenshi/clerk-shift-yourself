extends Node
## Run statistics. They survive failures and new games.

const HISTORY := 5      # runs listed on the statistics screen
const RESULTS := ["fired", "final", "abandoned"]

var path := "user://stats.json"
var data: Dictionary = {}


func _ready() -> void:
	load_stats()


func defaults() -> Dictionary:
	return {"runs": 0, "finals": 0, "fired": 0, "demotions": 0, "best_level": 0,
		"days": 0, "tasks": 0, "kills": 0, "history": []}


## A missing or damaged file, or damaged values in it, give the defaults.
func load_stats() -> void:
	data = defaults()
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path)) != OK \
			or not parser.data is Dictionary:
		return
	var saved: Dictionary = parser.data
	var top: int = Balance.PROMOTION_REP.size() - 1
	for key in data:
		if key != "history":
			data[key] = _number(saved.get(key))
	data["best_level"] = mini(data["best_level"], top)
	var history: Variant = saved.get("history")
	if history is Array:
		for item in history:
			if item is Dictionary and data["history"].size() < HISTORY:
				var result: String = str(item.get("result"))
				data["history"].append({"name": str(item.get("name", "")),
					"level": mini(_number(item.get("level")), top), "days": _number(item.get("days")),
					"result": result if result in RESULTS else "abandoned"})


func _number(value: Variant) -> int:
	return maxi(0, int(value)) if value is int or value is float else 0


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
	if history.size() > HISTORY:
		history.resize(HISTORY)
	save_stats()
