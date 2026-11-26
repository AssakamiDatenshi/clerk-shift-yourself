extends "res://tests/balance_sim.gd"
## The balance simulator taught the work activities: seconds for every mini-game, quality
## of the work, only the tasks counted (no lunch money, no thieves).
## godot --headless --path . res://tests/check_work_balance.tscn --quit-after 200000
## An estimate of a person, not a person.

# seconds per piece of each mini-game, and how often the work is graded great or good
const WORK := {
	"attentive": {"file": 1.5, "place": 1.8, "count": 1.5, "digit": 1.0, "stamp": 1.4, "call": 1.8, "coffee": 3.2,
		"paper": 2.2, "jam": 0.55, "clause": 1.5, "great": 0.8, "good": 0.17},
	"average": {"file": 2.1, "place": 2.5, "count": 2.0, "digit": 1.5, "stamp": 2.0, "call": 2.6, "coffee": 4.2,
		"paper": 3.0, "jam": 0.75, "clause": 2.2, "great": 0.5, "good": 0.4},
}
const SIM_DAYS := 200

var _work: Dictionary
var _task_rep := 0.0
var _pay := 0.0


func _ready() -> void:
	Stats.path = "user://agent_work_sim_stats.json"
	SaveManager.path = "user://agent_work_sim_run.json"
	Config.path = "user://agent_work_sim_settings.json"
	Stats.load_stats()
	seed(12345)
	Sound.process_mode = Node.PROCESS_MODE_DISABLED
	for skill_name in SKILLS:
		skill = SKILLS[skill_name]
		_work = WORK[skill_name]
		print("--- %s" % skill_name)
		print("floor | appeared | done | late | unfinished | share | pay | task rep | quota met (of the quota), days with at least n tasks")
		for at_level in GameState.positions.size():
			_floor(at_level)
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	Sound.quit_game()


func _floor(at_level: int) -> void:
	var sum := {"appeared": 0.0, "done": 0.0, "late": 0.0, "unfinished": 0.0, "pay": 0.0, "rep": 0.0}
	var counts: Array = []
	for _day in SIM_DAYS:
		GameState.new_run("Sim")
		GameState.run["level"] = at_level
		GameState.run["rep"] = 500
		GameState.run["money"] = 1000
		_task_rep = 0.0
		_pay = 0.0
		var result := day(at_level)
		counts.append(int(result["done"]))
		for key in ["appeared", "done", "late", "unfinished"]:
			sum[key] += result[key]
		sum["pay"] += _pay
		sum["rep"] += _task_rep + result["late"] * Balance.LATE_REP + result["unfinished"] * Balance.UNFINISHED_REP
	for key in sum:
		sum[key] /= SIM_DAYS
	var quota := int(Balance.DAY_QUOTA[at_level])
	var met := counts.filter(func(n): return n >= quota).size()
	var shares: Array = []
	for n in range(3, 11):
		shares.append("%d:%d" % [n, roundi(100.0 * counts.filter(func(c): return c >= n).size() / SIM_DAYS)])
	print("%5d | %8.1f | %4.1f | %4.1f | %10.1f | %4.0f%% | %4.0f | %+8.0f | %3.0f%% (of %d)  days with at least n done: %s" % [
		at_level + 1, sum["appeared"], sum["done"], sum["late"], sum["unfinished"],
		100.0 * sum["done"] / sum["appeared"], sum["pay"], sum["rep"], 100.0 * met / SIM_DAYS, quota, " ".join(shares)])


func _game_seconds(game: String) -> float:
	match game:
		"file":
			return int(Balance.FILE_DOCUMENTS[level]) * float(_work["file"])
		"copier":
			return float(_work["place"]) + float(_work["count"]) + float(Balance.COPIER_SECONDS[level]) + 0.7
		"report":
			return int(Balance.REPORT_KEYS[level]) * float(skill["key"]) \
				+ int(Balance.REPORT_DIGITS[level]) * float(_work["digit"])
		"stamp":
			return int(Balance.STAMP_DOCUMENTS[level]) * float(_work["stamp"])
		"phone":
			return 0.6 + int(Balance.PHONE_CALLS[level]) * float(_work["call"])
		"coffee":
			return float(_work["coffee"])
		"paper":
			return float(_work["paper"])
		"jam":
			return int(Balance.JAM_PULLS[level]) * float(_work["jam"])
		"contract":
			return int(Balance.CONTRACT_CLAUSES[level]) * float(_work["clause"]) \
				+ int(Balance.CONTRACT_STROKES[level]) * float(skill["key"])
	return super._game_seconds(game)


func _do_step(task: Dictionary) -> void:
	var step := manager.step_of(task)
	var target: Vector2i = cells[step["person"]] if step.has("person") else _object_cell(step["object"])
	_walk_to(target)
	if not manager.active.has(task) or elapsed >= Balance.DAY_SECONDS:
		return
	var game: String = step.get("game", "")
	_pass_time(_game_seconds(game))
	if not manager.active.has(task) or elapsed >= Balance.DAY_SECONDS:
		return
	var quality := -1.0
	if game != "" and game != "decision":
		var roll := randf()
		quality = 1.0 if roll < _work["great"] else 0.7 if roll < _work["great"] + _work["good"] else 0.2
	var before := manager.done
	manager.advance(task, quality)
	if manager.done > before:
		_task_rep += task["rep"]
		_pay += task["pay"]
