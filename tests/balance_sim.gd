extends Node
## Balance simulator: plays working days with the real task logic and real walking distances.
## godot --headless --path . res://tests/balance_sim.tscn
## It is an estimate of a person, not a person: see SKILLS.

const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Lunch := preload("res://scripts/lunch.gd")
const STEP := 0.1
const DAYS_PER_LEVEL := 40
const CAREERS := 120
const MAX_CAREER_DAYS := 80
# react: pause at every interaction; walk: detour factor; key/doc/hit: seconds per press in
# mini-games; hold: tasks carried at once
const SKILLS := {
	"attentive": {"react": 0.6, "walk": 1.15, "key": 0.45, "doc": 0.6, "hit": 1.0, "hold": 3},
	"average":   {"react": 1.1, "walk": 1.35, "key": 0.65, "doc": 0.85, "hit": 1.5, "hold": 2},
}

var level := 0
var skill: Dictionary
var map: FloorMap
var cells: Dictionary = {}   # person id -> cell
var manager: TaskManager
var lunch: Lunch
var pos := Vector2.ZERO
var elapsed := 0.0
var _path_cache: Dictionary = {}


func _ready() -> void:
	Stats.path = "user://agent_D_sim_stats.json"
	SaveManager.path = "user://agent_D_sim_run.json"
	Config.path = "user://agent_D_sim_settings.json"
	Stats.load_stats()
	seed(12345)
	Sound.process_mode = Node.PROCESS_MODE_DISABLED
	print("day %d s, %d simulated days per level" % [int(Balance.DAY_SECONDS), DAYS_PER_LEVEL])
	for skill_name in SKILLS:
		skill = SKILLS[skill_name]
		print("--- %s" % skill_name)
		print("level | appeared | done | late | unfinished | done/appeared | salary | reputation | quota met")
		var salaries: Array = []
		for at_level in GameState.positions.size():
			salaries.append(_report(at_level))
		_prices(salaries)
	for skill_name in SKILLS:
		skill = SKILLS[skill_name]
		_careers(skill_name, false)
		_careers(skill_name, true)
		_careers(skill_name, true, 1)
		_careers(skill_name, true, 2)
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	get_tree().quit()


## Returns the average salary of a day.
func _report(at_level: int) -> float:
	var sum := {"appeared": 0.0, "done": 0.0, "late": 0.0, "unfinished": 0.0, "pay": 0.0, "rep": 0.0, "quota": 0.0}
	for _day in DAYS_PER_LEVEL:
		GameState.new_run("Sim")
		GameState.run["level"] = at_level
		GameState.run["rep"] = 500
		GameState.run["money"] = 1000
		var result := day(at_level)
		for key in sum:
			sum[key] += result[key]
	for key in sum:
		sum[key] /= DAYS_PER_LEVEL
	print("%5d | %8.1f | %4.1f | %4.1f | %10.1f | %12.0f%% | %6.0f | %+10.0f | %7.0f%%" % [at_level + 1,
		sum["appeared"], sum["done"], sum["late"], sum["unfinished"], 100.0 * sum["done"] / sum["appeared"],
		sum["pay"], sum["rep"], 100.0 * sum["quota"]])
	return sum["pay"]


## Working days needed to save up for every purchase on the floors where it is sold: the salary
## minus an ordinary lunch, with nothing else bought.
func _prices(salaries: Array) -> void:
	var items: Array = [["watch", "watch", Balance.WATCH_PRICES[1]]]
	for group in [["cards", Balance.CARD_PRICES], ["barber", Balance.LOOK_PRICES]]:
		for part in group[1]:
			for tier in range(1, group[1][part].size()):
				items.append(["%s %d" % [part, tier], group[0], group[1][part][tier]])
	for tier in range(1, Balance.SUIT_PRICES.size()):
		items.append(["suit %d" % tier, "atelier", Balance.SUIT_PRICES[tier]])
	for tier in range(1, Balance.CAR_PRICES.size()):
		items.append(["car %d" % tier, "cars", Balance.CAR_PRICES[tier]])
	var net: Array = []
	for at_level in salaries.size():
		net.append(salaries[at_level] - (Balance.LUNCH_CHEAP_COST if at_level >= Balance.LUNCH_FROM_LEVEL else 0))
	print("days to save for a purchase, by floor (salary after lunch: %s)" % [net.map(func(value): return roundi(value))])
	for item in items:
		var cells: Array = []
		for at_level in salaries.size():
			cells.append("   -" if at_level < Balance.UNLOCK_LEVEL[item[1]] else "%4.1f" % (item[2] / maxf(1.0, net[at_level])))
		print("  %-10s $%-5d %s" % [item[0], item[2], " | ".join(cells)])


## Whole runs: how often they reach the finale before the warnings for a missed quota end
## them, and in how many days. Without cars the hero buys only the bar and lunch (so the money
## left is everything he could spend); a driver buys every next car as soon as he can.
## demotions: a long run, where the roulette of fate throws the hero one floor down from the
## director's floor that many times.
func _careers(skill_name: String, driver: bool, demotions: int = 0) -> void:
	var totals: Array = []
	var savings: Array = []     # money of the finished runs
	var cars := [0, 0, 0, 0]    # finished runs by the car they ended with
	var worth: Array = []       # money plus the price of the cars in the finished runs
	var per_level := [0.0, 0.0, 0.0, 0.0, 0.0]
	var money := 0.0
	var fired := 0
	var fired_on := [0, 0, 0, 0, 0]
	for _career in CAREERS:
		GameState.new_run("Sim")
		var days := 0
		var finished := false
		var out := false
		var left := demotions
		var on_top_floors := 0
		while days < MAX_CAREER_DAYS and not finished and not out:
			days += 1
			var at_level := GameState.level()
			per_level[at_level] += 1.0 / CAREERS
			var result := day(at_level)
			finished = at_level == 4 and result["done"] >= Balance.BOSS_TASKS
			if not finished and result["quota"] < 1.0:
				out = GameState.give_warning()
				if out:
					fired += 1
					fired_on[at_level] += 1
					break
			if driver:
				_buy_car()
			if GameState.pay(Balance.BAR_COST):
				GameState.visit_bar()
			GameState.start_new_day()
			GameState.promote()
			on_top_floors = on_top_floors + 1 if GameState.level() == 3 else 0
			if left > 0 and on_top_floors == 2:
				left -= 1
				on_top_floors = 0
				GameState.apply_fate("demote")
		money += float(GameState.run["money"]) / CAREERS
		if finished:
			totals.append(days)
			savings.append(int(GameState.run["money"]))
			cars[int(GameState.run["car"])] += 1
			var total := int(GameState.run["money"])
			for tier in int(GameState.run["car"]) + 1:
				total += int(Balance.CAR_PRICES[tier])
			worth.append(total)
	totals.sort()
	savings.sort()
	worth.sort()
	if driver:
		print("  drivers (%s, demoted %d times): finished runs by car - on foot %d, old %d, used German %d, supercar %d" % [
			skill_name, demotions, cars[0], cars[1], cars[2], cars[3]])
		if not worth.is_empty():
			print("    saved in all, cars included: median %d, most %d" % [worth[worth.size() / 2], worth.back()])
		return
	if totals.is_empty():
		totals = [0]
	var minutes: float = totals[totals.size() / 2] * (Balance.DAY_SECONDS + 35.0) / 60.0
	var shares := per_level.map(func(value): return snappedf(value, 0.1))
	var won := 0 if totals == [0] else totals.size()
	if not savings.is_empty():
		print("career %s: money of finished runs without cars - median %d, upper quarter %d, best tenth %d" % [skill_name,
			savings[savings.size() / 2], savings[savings.size() * 3 / 4], savings[savings.size() * 9 / 10]])
	print("career %s: finale %d%%, fired %d%% (by floor %s); finished runs: median %d days (about %.0f min); days per level %s, money left %.0f" % [
		skill_name, roundi(100.0 * won / CAREERS), roundi(100.0 * fired / CAREERS), fired_on,
		totals[totals.size() / 2], minutes, shares, money])


## The evening visit to the car dealer: the next car, if it is sold already and affordable.
func _buy_car() -> void:
	var next: int = int(GameState.run["car"]) + 1
	if GameState.unlocked("cars") and next < Balance.CAR_PRICES.size() and GameState.pay(Balance.CAR_PRICES[next]):
		GameState.run["car"] = next


# ---------------------------------------------------------------- one day

func day(at_level: int) -> Dictionary:
	level = at_level
	_path_cache = {}
	map = FloorMap.new()
	map.load_floor(GameState.position_floor(level))
	var people := Staff.alive(level)
	cells = {}
	for person in people:
		cells[person["id"]] = person["cell"]
		if person["spot"] != "walk":
			map.block(person["cell"])
	pos = map.center(map.spawn)
	elapsed = 0.0
	manager = TaskManager.new()
	manager.setup(level, people)
	lunch = Lunch.new()
	lunch.level = level
	var rep_before: int = GameState.run["rep"]
	var went_to_lunch := false
	while elapsed < Balance.DAY_SECONDS:
		if lunch.applies() and not went_to_lunch and _clock() >= Balance.LUNCH_START:
			went_to_lunch = true
			_walk_to(_object_cell("cafeteria"))
			lunch.eat("cheap" if GameState.can_pay(Balance.LUNCH_CHEAP_COST) else "tea", _clock())
			continue
		var choice := _choose()
		if choice.is_empty():
			_pass_time(0.5)
		elif choice.has("offer"):
			var offer: Dictionary = choice["offer"]
			_walk_to(cells[offer["giver"]])
			if elapsed < Balance.DAY_SECONDS and manager.offers.has(offer):
				manager.take(offer)
		else:
			_do_step(choice["task"])
	var done := manager.done
	var unfinished: int = manager.active.size()
	var late := manager.late
	var appeared := manager.appeared
	lunch.miss()
	var summary := manager.finish_day()
	return {"appeared": appeared, "done": done, "late": late, "unfinished": unfinished,
		"pay": summary["pay"], "rep": int(GameState.run["rep"]) - rep_before,
		"quota": 1.0 if summary["quota_met"] else 0.0}


func _clock() -> int:
	return int(lerpf(Balance.DAY_START, Balance.DAY_END, clampf(elapsed / Balance.DAY_SECONDS, 0.0, 1.0)))


func _pass_time(seconds: float) -> void:
	while seconds > 0.001 and elapsed < Balance.DAY_SECONDS:
		var delta := minf(STEP, seconds)
		seconds -= delta
		elapsed += delta
		manager.update(delta)
		lunch.update(_clock())


## Cells walked from a point to a target and the point where the walk ends.
func _path(from: Vector2i, target: Vector2i) -> Array:
	var key := [from, target]
	if not _path_cache.has(key):
		var path := map.path_to(from, target)
		var end := from if path.is_empty() else map.cell_of(path[path.size() - 1])
		_path_cache[key] = [maxi(0, path.size() - 1), end]
	return _path_cache[key]


func _seconds(from: Vector2i, target: Vector2i) -> float:
	return _path(from, target)[0] * 32.0 / Balance.PLAYER_SPEED * float(skill["walk"])


func _walk_to(target: Vector2i) -> void:
	var from := map.cell_of(pos)
	# real walks vary: wrong turns, looking for the arrow
	_pass_time(_seconds(from, target) * randf_range(0.85, 1.5) + float(skill["react"]) * randf_range(0.6, 1.6))
	pos = map.center(_path(from, target)[1])


func _object_cell(object: String, from: Variant = null) -> Vector2i:
	var start: Vector2i = map.cell_of(pos) if from == null else from
	var best := Vector2i.ZERO
	var best_length := INF
	for cell in map.cells_of(object):
		if map.free_neighbours(cell).is_empty():
			continue
		var length: int = _path(start, cell)[0]
		if length < best_length:
			best_length = length
			best = cell
	return best


func _game_seconds(game: String) -> float:
	match game:
		"sort":
			return int(Balance.SORT_DOCUMENTS[level]) * float(skill["doc"])
		"report":
			return int(Balance.REPORT_KEYS[level]) * float(skill["key"])
		"meeting":
			# a narrower or faster zone costs more attempts
			return int(Balance.MEETING_HITS[level]) * float(skill["hit"]) * sqrt(0.24 / float(Balance.MEETING_ZONE[level])) \
				* sqrt(float(Balance.MEETING_SPEED[level]) / 0.75)
	return 0.0  # decisions are made with the clock stopped


## Seconds needed to finish the remaining steps of a task, walking from a cell.
func _need(task: Dictionary, from: Vector2i) -> float:
	var total := 0.0
	for i in range(task["step"], task["steps"].size()):
		var step: Dictionary = task["steps"][i]
		var target: Vector2i = cells[step["person"]] if step.has("person") else _object_cell(step["object"], from)
		total += _seconds(from, target) + float(skill["react"]) + _game_seconds(step.get("game", ""))
		from = _path(from, target)[1]
	return total


func _do_step(task: Dictionary) -> void:
	var step := manager.step_of(task)
	var target: Vector2i = cells[step["person"]] if step.has("person") else _object_cell(step["object"])
	_walk_to(target)
	if not manager.active.has(task) or elapsed >= Balance.DAY_SECONDS:
		return
	_pass_time(_game_seconds(step.get("game", "")))
	if manager.active.has(task) and elapsed < Balance.DAY_SECONDS:
		manager.advance(task)


## What an attentive person would do next: the most urgent task that can still be made,
## or pick up one more assignment if it fits.
func _choose() -> Dictionary:
	var here := map.cell_of(pos)
	var urgent: Dictionary = {}
	var urgent_slack := INF
	var queued := 0.0
	var fallback: Dictionary = {}
	for task in manager.active:
		var need := _need(task, here)
		var slack: float = task["time_left"] - need
		if slack >= -0.5:
			queued += need
			if slack < urgent_slack:
				urgent_slack = slack
				urgent = task
		else:
			fallback = task
	if manager.active.size() < mini(int(skill["hold"]), Balance.MAX_ACTIVE):
		var best: Dictionary = {}
		var best_score := INF
		for offer in manager.offers:
			var walk: float = _seconds(here, cells[offer["giver"]]) + float(skill["react"])
			var need := _need(offer, _path(here, cells[offer["giver"]])[1])
			if need + queued * 0.7 > offer["time"] * 0.92:
				continue
			if not urgent.is_empty() and walk > urgent_slack * 0.6:
				continue
			var score := walk + need * 0.5
			if score < best_score:
				best_score = score
				best = offer
		if not best.is_empty() and (urgent.is_empty() or best_score < 14.0):
			return {"offer": best}
	if not urgent.is_empty():
		return {"task": urgent}
	if not fallback.is_empty():
		return {"task": fallback}
	return {}
