extends Node
## Run statistics. They survive failures and new games.

const HISTORY := 5      # runs listed on the statistics screen
const RESULTS := ["fired", "final", "abandoned"]
const Difficulty := preload("res://scripts/difficulty.gd")

var path := "user://stats.json"
var data: Dictionary = {}


func _ready() -> void:
	load_stats()


func defaults() -> Dictionary:
	return {"runs": 0, "finals": 0, "fired": 0, "demotions": 0, "best_level": 0,
		"days": 0, "tasks": 0, "kills": 0, "history": [],
		# how many runs got to each position, the best one of the run going on, and the
		# fewest days a finale ever took (0: none yet)
		"reached": [0, 0, 0, 0, 0], "run_best": 0, "best_days": 0,
		# the records, kept apart for every difficulty (see record_defaults)
		"by": _records()}


## What is remembered for one difficulty; "best_days" 0: no finale yet.
func record_defaults() -> Dictionary:
	return {"runs": 0, "finals": 0, "fired": 0, "best_level": 0, "best_days": 0}


func _records() -> Dictionary:
	var result := {}
	for id in Balance.DIFFICULTIES:
		result[id] = record_defaults()
	return result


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
		if data[key] is int:
			data[key] = _number(saved.get(key))
	data["best_level"] = mini(data["best_level"], top)
	data["run_best"] = mini(data["run_best"], top)
	var history: Variant = saved.get("history")
	if history is Array:
		for item in history:
			if item is Dictionary and data["history"].size() < HISTORY:
				var result: String = str(item.get("result"))
				data["history"].append({"name": str(item.get("name", "")),
					"difficulty": Difficulty.valid(item.get("difficulty")),
					"level": mini(_number(item.get("level")), top), "days": _number(item.get("days")),
					"result": result if result in RESULTS else "abandoned"})
	var reached: Variant = saved.get("reached")
	for level in data["reached"].size():
		if reached is Array:
			if level < reached.size():
				data["reached"][level] = _number(reached[level])
		else:
			data["reached"][level] = _estimate(level)
	var records: Variant = saved.get("by")
	if records is Dictionary:
		for id in data["by"]:
			if records.get(id) is Dictionary:
				for key in data["by"][id]:
					data["by"][id][key] = _number(records[id].get(key))
				data["by"][id]["best_level"] = mini(data["by"][id]["best_level"], top)
	else:
		# a file of an earlier version: everything it knows was played on the base difficulty
		var base: Dictionary = data["by"][Balance.DIFFICULTIES[0]]
		for key in base:
			base[key] = data[key]


## For a file of an earlier version, which did not count the positions: every run began as
## an intern; for the higher ones what the history and the best result still tell.
func _estimate(level: int) -> int:
	if level == 0:
		return data["runs"]
	var known: Array = data["history"].filter(func(item): return item["level"] >= level)
	return maxi(known.size(), 1 if data["best_level"] >= level else 0)


func _number(value: Variant) -> int:
	return maxi(0, int(value)) if value is int or value is float else 0


func save_stats() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))


## The records of one difficulty.
func record(id: String) -> Dictionary:
	return data["by"][Difficulty.valid(id)]


func run_started(difficulty: String = "intern") -> void:
	record(difficulty)["runs"] += 1
	data["runs"] = int(data["runs"]) + 1
	data["reached"][0] = int(data["reached"][0]) + 1
	data["run_best"] = 0
	save_stats()


## A position is counted once in a run, however often the hero comes back to it.
func reached_level(level: int) -> void:
	var own := record(Difficulty.current())
	own["best_level"] = maxi(int(own["best_level"]), level)
	data["best_level"] = maxi(int(data["best_level"]), level)
	for passed in range(int(data["run_best"]) + 1, mini(level + 1, data["reached"].size())):
		data["reached"][passed] = int(data["reached"][passed]) + 1
	data["run_best"] = maxi(int(data["run_best"]), level)
	save_stats()


func demoted() -> void:
	data["demotions"] = int(data["demotions"]) + 1
	save_stats()


## result: "fired", "final" or "abandoned"
func run_ended(run: Dictionary, result: String) -> void:
	if run.is_empty():
		return
	var difficulty := Difficulty.valid(run.get("difficulty"))
	var own := record(difficulty)
	if result == "fired":
		own["fired"] += 1
	elif result == "final":
		own["finals"] += 1
		var quickest: int = own["best_days"]
		own["best_days"] = int(run["day"]) if quickest == 0 else mini(quickest, int(run["day"]))
	own["best_level"] = maxi(int(own["best_level"]), int(run["level"]))
	if result == "fired":
		data["fired"] = int(data["fired"]) + 1
	elif result == "final":
		data["finals"] = int(data["finals"]) + 1
		var fastest: int = data["best_days"]
		data["best_days"] = int(run["day"]) if fastest == 0 else mini(fastest, int(run["day"]))
	data["days"] = int(data["days"]) + int(run["day"])
	data["tasks"] = int(data["tasks"]) + int(run["counters"]["tasks"])
	data["kills"] = int(data["kills"]) + int(run["counters"]["kills"])
	var history: Array = data["history"]
	history.push_front({"name": run["name"], "difficulty": difficulty, "level": run["level"],
		"days": run["day"], "result": result})
	if history.size() > HISTORY:
		history.resize(HISTORY)
	save_stats()
