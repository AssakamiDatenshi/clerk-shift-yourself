extends Node
## Balance simulator: plays working days with the real task logic, rules and real walking
## distances - the quality of every activity, the lunch queue and its counter game, tiredness
## and medicines, thieves, the assistant - and whole careers with the evenings in between:
## required suits and watches, rent, the wage, dinner, the pharmacy, stations, optional
## purchases, cars, the bar, warnings and demotions, letters of the boss and the wheel.
## The single days are calibrated against the office bot (tests/walkthrough.gd).
## godot --headless --path . res://tests/balance_sim.tscn --quit-after 400000
## "-- careers 600" sets the number of careers per kind of player, "-- floors" only measures
## single days, "-- careers 600 short" prints only the main careers, "-- careers 600 only
## attentive/sensible,average/killer" prints just these (several runs may work side by side).
## "diff employee" plays on a difficulty (default intern). Styles "nohelp", "starver" and
## "slob" go without the assistant, without food and without the barber.
## It is an estimate of a person, not a person: see SKILLS.

const FloorMap := preload("res://scripts/floor_map.gd")
const Staff := preload("res://scripts/staff.gd")
const TaskManager := preload("res://scripts/task_manager.gd")
const Lunch := preload("res://scripts/lunch.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
const Suspicion := preload("res://scripts/suspicion.gd")
const Roulette := preload("res://scripts/roulette_logic.gd")
const DayEffects := preload("res://scripts/day_effects.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const Assistant := preload("res://scripts/assistant.gd")
const Thieves := preload("res://scripts/thieves.gd")
const Grooming := preload("res://scripts/grooming.gd")
const DayEvents := preload("res://scripts/day_events.gd")
const PLACE_OF := {"suit": "atelier", "watch": "watch", "card": "cards"}   # where each kind is sold
const SEEDS := 8     # runs share this many sets of floors: building one takes a while
const STEP := 0.25
const DAYS_PER_LEVEL := 150
const CAREERS := 400
const MAX_CAREER_DAYS := 120
# react: pause at every interaction; walk: detour factor; hold: tasks carried at once;
# key, doc, hit and the rest: seconds per piece of each mini-game; great, good: how often the
# work is graded so (the rest is poor); notice: how often a theft is seen in time;
# skip_lunch: how often lunch is forgotten
const SKILLS := {
	# flawless play: nothing forgotten, every piece of work done well and fast
	"perfect": {"react": 0.45, "walk": 1.0, "hold": 4, "key": 0.34, "doc": 0.45, "hit": 0.85, "file": 1.15,
		"place": 1.35, "count": 1.15, "digit": 0.75, "stamp": 1.05, "call": 1.35, "coffee": 2.9, "paper": 1.9,
		"jam": 0.5, "clause": 1.1, "great": 0.95, "good": 0.05, "notice": 1.0, "skip_lunch": 0.0,
		"waits_queue": true, "tray": 1.0},
	"attentive": {"react": 0.7, "walk": 1.05, "hold": 3, "key": 0.45, "doc": 0.6, "hit": 1.0, "file": 1.5,
		"place": 1.8, "count": 1.5, "digit": 1.0, "stamp": 1.4, "call": 1.8, "coffee": 3.4, "paper": 2.4,
		"jam": 0.6, "clause": 1.5, "great": 0.7, "good": 0.25, "notice": 0.9, "skip_lunch": 0.03,
		"waits_queue": true, "tray": 0.9},
	"average": {"react": 1.05, "walk": 1.22, "hold": 2, "key": 0.55, "doc": 0.75, "hit": 1.3, "file": 1.8,
		"place": 2.1, "count": 1.7, "digit": 1.25, "stamp": 1.7, "call": 2.2, "coffee": 3.9, "paper": 2.8,
		"jam": 0.7, "clause": 1.85, "great": 0.45, "good": 0.4, "notice": 0.65, "skip_lunch": 0.12,
		"waits_queue": false, "tray": 0.65},
}
# how the money is spent: meals "good" (whenever the required purchases are safe), "cheap" or
# "tea"; extras: optional cards, barber and better clothes; cars: every next car as soon as
# it can be paid; kill: gets rid of a thief or a rival every few evenings
const STYLES := {
	"sensible": {"meal": "good", "extras": true, "cars": false, "kill": false},
	"nohelp":   {"meal": "good", "extras": true, "cars": false, "kill": false, "helper": false},
	"starver":  {"meal": "tea", "extras": true, "cars": false, "kill": false, "starve": true},
	"slob":     {"meal": "good", "extras": true, "cars": false, "kill": false, "slob": true},
	"frugal":   {"meal": "cheap", "extras": false, "cars": false, "kill": false},
	"hungry":   {"meal": "tea", "extras": true, "cars": false, "kill": false},
	"glutton":  {"meal": "glutton", "extras": false, "cars": false, "kill": false},
	"driver":   {"meal": "cheap", "extras": false, "cars": true, "kill": false},
	"killer":   {"meal": "good", "extras": true, "cars": false, "kill": true},
}

var level := 0
var skill: Dictionary
var style: Dictionary = STYLES["sensible"]
var map: FloorMap
var cells: Dictionary = {}   # person id -> cell
var keys_cell := Vector2i.ZERO  # where the one in charge sits: credit is claimed there
var manager: TaskManager
var lunch: Lunch
var pos := Vector2.ZERO
var elapsed := 0.0
var thieves: Array = []      # {"due", "start", "end", "done"}
var caught := 0
var robbed := 0
var _debt := 0.0             # seconds spent stopping a thief, taken from the day
var _path_cache: Dictionary = {}   # floor -> {[from, to] -> [length, end]}
var _staff: Dictionary = {}       # floor -> everybody who ever worked there
var _objects: Dictionary = {}     # object -> its cells on the floor of the day
var _floor_key := ""
var helper: RefCounted           # the assistant of the day (the game's own code), or null
var stub: Stub                   # what he sees of the office
var difficulty := "intern"


## The office as the assistant needs it.
class Stub:
	var sim: Node
	var map: RefCounted
	var tasks: RefCounted
	var player := {"pos": Vector2.ZERO}

	func person_position(id: String) -> Vector2:
		return map.center(sim.cells.get(id, map.spawn))

	func object_point(object: String, from: Vector2) -> Vector2:
		var best := from
		var distance := INF
		for cell in map.cells_of(object):
			if from.distance_to(map.center(cell)) < distance:
				best = map.center(cell)
				distance = from.distance_to(best)
		return best


func _ready() -> void:
	var suffix := str(OS.get_process_id())
	Stats.path = "user://agent_bot_sim%s_stats.json" % suffix
	SaveManager.path = "user://agent_bot_sim%s_run.json" % suffix
	Config.path = "user://agent_bot_sim%s_settings.json" % suffix
	Stats.load_stats()
	seed(12345)
	Sound.process_mode = Node.PROCESS_MODE_DISABLED
	var args := OS.get_cmdline_user_args()
	if args.has("diff"):
		difficulty = str(args[args.find("diff") + 1])
	var careers := CAREERS
	if args.has("careers"):
		careers = int(args[args.find("careers") + 1])
	print("day %d s, %d simulated days per floor, %d careers" % [int(Balance.DAY_SECONDS), DAYS_PER_LEVEL, careers])
	if args.has("only"):
		for pair in str(args[args.find("only") + 1]).split(","):
			var parts := pair.split("/")
			skill = SKILLS[parts[0]]
			_careers(parts[0], parts[1], careers, int(parts[2]) if parts.size() > 2 else 0)
		_finish()
		return
	if not args.has("short"):
		for skill_name in SKILLS:
			skill = SKILLS[skill_name]
			print("--- %s: single days (dressed as the floor below asks)" % skill_name)
			print("floor | appeared | done | share | late | quota (met) | pay | reputation/day | days to promotion | thieves caught/robbed")
			for at_level in GameState.positions.size():
				_report(at_level)
	if not args.has("floors"):
		for skill_name in SKILLS:
			skill = SKILLS[skill_name]
			for style_name in STYLES:
				if args.has("short") and not style_name in ["sensible", "driver", "killer"]:
					continue
				_careers(skill_name, style_name, careers, 0)
			_careers(skill_name, "driver", careers, 1)
	_finish()


func _finish() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	Sound.quit_game()


## The clothes a hero has when he arrives on a floor.
func _dress_for(at_level: int) -> void:
	for kind in Wardrobe.KINDS:
		var tier := Wardrobe.required(kind, at_level - 1) if at_level > 0 else 0
		if tier > 0:
			var id := Wardrobe.cheapest(kind, tier)
			if not Wardrobe.owns(kind, id):
				GameState.run[Wardrobe.OWNED[kind]].append(id)
			GameState.run[kind] = id


func _report(at_level: int) -> void:
	var sum := {"appeared": 0.0, "done": 0.0, "late": 0.0, "pay": 0.0, "rep": 0.0, "quota": 0.0}
	caught = 0
	robbed = 0
	style = STYLES["sensible"]
	var counts: Array = []
	var rush := [0, 0, 0]   # rush assignments offered, finished, late
	for _day in DAYS_PER_LEVEL:
		_new_run()
		GameState.run["level"] = at_level
		_dress_for(at_level)
		var start := GameState.threshold(at_level) + 40
		GameState.run["rep"] = start
		GameState.run["money"] = 1000
		# what the position asks for next is worn too, so that the cap does not hide the rise
		if not GameState.is_top():
			for kind in Wardrobe.KINDS:
				if Wardrobe.tier(kind) < Wardrobe.required(kind):
					var id := Wardrobe.cheapest(kind, Wardrobe.required(kind))
					GameState.run[Wardrobe.OWNED[kind]].append(id)
					GameState.run[kind] = id
		var result := day(at_level)
		counts.append(int(result["done"]))
		for key in ["appeared", "done", "late", "pay", "quota"]:
			sum[key] += result[key]
		for i in 3:
			rush[i] += int(result["rush"][i])
		sum["rep"] += int(GameState.run["rep"]) - start
	for key in sum:
		sum[key] /= DAYS_PER_LEVEL
	var rise := 0.0
	if at_level < GameState.positions.size() - 1:
		rise = float(GameState.threshold(at_level + 1) - GameState.threshold(at_level)) / maxf(1.0, sum["rep"])
	print("%5d | %8.1f | %4.1f | %4.0f%% | %4.1f | %5d (%3.0f%%) | %4.0f | %+8.0f | %6.1f | %.2f / %.2f" % [at_level + 1,
		sum["appeared"], sum["done"], 100.0 * sum["done"] / sum["appeared"], sum["late"], Difficulty.quota(at_level),
		100.0 * sum["quota"], sum["pay"], sum["rep"], rise, float(caught) / DAYS_PER_LEVEL,
		float(robbed) / DAYS_PER_LEVEL])
	var spread: Array = []
	for n in range(2, 10):
		spread.append("%d:%d" % [n, roundi(100.0 * counts.filter(func(count): return count >= n).size() / counts.size())])
	print("      days with at least n done, %%: %s" % " ".join(spread))
	print("      rush a day: offered %.2f, done %.2f, late %.2f" % [float(rush[0]) / DAYS_PER_LEVEL,
		float(rush[1]) / DAYS_PER_LEVEL, float(rush[2]) / DAYS_PER_LEVEL])


# ---------------------------------------------------------------- careers

## A new run on one of a few sets of floors.
func _new_run() -> void:
	GameState.new_run("Sim", difficulty)
	GameState.run["seed"] = randi() % SEEDS


## Whole runs from the basement: how often they reach the finale, what ends the others, how
## many days they take and where the money goes. demotions: a long run, in which the wheel
## of fate throws the hero down from the director's floor that many times.
func _careers(skill_name: String, style_name: String, careers: int, demotions: int) -> void:
	style = STYLES[style_name]
	var days_won: Array = []
	var money_won: Array = []
	var worth: Array = []
	var cars := [0, 0, 0, 0]
	var per_level := [0.0, 0.0, 0.0, 0.0, 0.0]
	var capped := [0.0, 0.0, 0.0, 0.0, 0.0]
	var quota_days := [0, 0, 0, 0, 0]
	var all_days := [0, 0, 0, 0, 0]
	var ends := {"warnings": [0, 0, 0, 0, 0], "wheel": 0, "stalled": 0}
	var fates := {"nothing": 0, "demote": 0, "fire": 0, "promote": 0}
	var lunches := [0, 0]
	var kills := 0
	var demoted := [0, 0, 0, 0, 0]
	var locked := 0
	var all_runs_days := 0
	var events := {}   # days of every event of the day (scripts/day_events.gd)
	for _career in careers:
		_new_run()
		var days := 0
		var result_of_run := ""
		var left := demotions
		var on_top := 0
		while result_of_run == "":
			days += 1
			var at_level := GameState.level()
			per_level[at_level] += 1.0 / careers
			if Wardrobe.capped():
				capped[at_level] += 1.0 / careers
			var today := DayEvents.current()
			if today != "":
				events[today] = int(events.get(today, 0)) + 1
			var result := day(at_level)
			lunches[0] += int(lunch.eaten)
			lunches[1] += int(lunch.applies())
			quota_days[at_level] += int(result["quota"])
			all_days[at_level] += 1
			if at_level == GameState.positions.size() - 1 and result["done"] >= Balance.BOSS_TASKS:
				result_of_run = "finale"
				break
			if result["quota"] < 1.0:
				if GameState.give_warning():
					result_of_run = "warnings"
					ends["warnings"][at_level] += 1
					break
				if GameState.last_penalty != "warning":
					demoted[at_level] += 1
			_evening()
			GameState.start_new_day()
			locked += int(Cabinet.locked())
			if not GameState.run["letter"].is_empty():
				var fate := Roulette.pick(GameState.run, randf())
				fates[fate] += 1
				GameState.apply_fate(fate)
				if fate == "fire":
					result_of_run = "wheel"
					ends["wheel"] += 1
					break
			for _i in 4:
				if not (GameState.run["welcome"] or GameState.can_promote()):
					break
				GameState.promote()
			on_top = on_top + 1 if GameState.level() == 3 else 0
			if left > 0 and on_top == 2:
				left -= 1
				on_top = 0
				GameState.apply_fate("demote")
			if days >= MAX_CAREER_DAYS:
				result_of_run = "stalled"
				ends["stalled"] += 1
		kills += int(GameState.run["counters"]["kills"])
		all_runs_days += days
		if result_of_run == "finale":
			days_won.append(days)
			money_won.append(int(GameState.run["money"]))
			cars[int(GameState.run["car"])] += 1
			var total := int(GameState.run["money"])
			for tier in int(GameState.run["car"]) + 1:
				total += int(Balance.CAR_PRICES[tier])
			worth.append(total)
	days_won.sort()
	money_won.sort()
	worth.sort()
	var won := days_won.size()
	var quota_share: Array = []
	for i in all_days.size():
		quota_share.append(roundi(100.0 * quota_days[i] / maxi(1, all_days[i])))
	var title := "%s %s/%s%s" % [difficulty, skill_name, style_name, "" if demotions == 0 else " demoted %d" % demotions]
	print("career %-32s finale %2d%% | warnings %2d%% (by floor %s) | fired by the wheel %2d%% | stalled %d%%" % [title,
		roundi(100.0 * won / careers), roundi(100.0 * _total(ends["warnings"]) / careers), ends["warnings"],
		roundi(100.0 * ends["wheel"] / careers), roundi(100.0 * ends["stalled"] / careers)])
	print("    all runs: %.1f days, demotions for warnings %.2f a run (by floor %s), mornings with a shut office %.2f a run" % [
		float(all_runs_days) / careers, float(_total(demoted)) / careers, demoted, float(locked) / careers])
	print("    events of the day: %d%% of the days %s" % [
		roundi(100.0 * _total(events.values()) / maxi(1, all_runs_days)), events])
	if won == 0:
		return
	print("    finished: days median %d (10%% %d, 90%% %d); money left median %d, upper tenth %d; cars foot %d / old %d / German %d / super %d; worth median %d, most %d" % [
		days_won[won / 2], days_won[won / 10], days_won[won * 9 / 10], money_won[won / 2], money_won[won * 9 / 10],
		cars[0], cars[1], cars[2], cars[3], worth[won / 2], worth.back()])
	print("    days per floor %s, of them at the ceiling %s; quota met %s%%; lunches %d%%; letters per run %.2f %s; kills %.2f" % [
		per_level.map(func(value): return snappedf(value, 0.1)), capped.map(func(value): return snappedf(value, 0.1)),
		quota_share, roundi(100.0 * lunches[0] / maxi(1, lunches[1])), float(_total(fates.values())) / careers, fates,
		float(kills) / careers])


func _total(list: Array) -> int:
	var sum := 0
	for value in list:
		sum += int(value)
	return sum


## Money not spent on pleasures: what the required suit and watch of this floor and the next
## still cost.
func _reserve() -> int:
	if GameState.is_top():
		return 0
	var total := 0
	for kind in Wardrobe.KINDS:
		var tier := Wardrobe.required(kind)
		if Wardrobe.tier(kind) < tier:
			total += Wardrobe.price_of(kind, Wardrobe.cheapest(kind, tier))
	return total


## The evening on the street: one action per place.
func _evening() -> void:
	var visited := {}
	for kind in Wardrobe.missing():
		var place: String = PLACE_OF[kind]
		if GameState.unlocked(place) and Wardrobe.wear(kind, Wardrobe.cheapest(kind, Wardrobe.required(kind))):
			visited[place] = true
	var bar := Difficulty.price(Balance.BAR_COST)
	if int(GameState.run["suspicion"]) >= 25 and GameState.pay(bar):
		GameState.visit_bar()
		visited["bar"] = true
	# the barber on the day the hair is due (the frugal let it grow a day longer)
	if not style.get("slob", false) \
			and Grooming.days_since() + 1 >= Balance.HAIRCUT_EVERY + (0 if style["extras"] else 1) and Grooming.cut():
		visited["barber"] = true
	var spare := int(GameState.run["money"]) - _reserve()
	if style["extras"]:
		if not visited.has("bar") and spare >= bar * 8 and GameState.pay(bar):
			GameState.visit_bar()
			spare -= bar
		# the next floor's clothes are bought ahead only from money far to spare
		for group in [["barber", Balance.LOOK_PRICES, "look"]]:
			if not GameState.unlocked(group[0]):
				continue
			var best := ""
			var best_price := INF
			for part in group[1]:
				var next: int = int(GameState.run[group[2]][part]) + 1
				if next < group[1][part].size() and Difficulty.price(group[1][part][next]) < best_price:
					best = part
					best_price = Difficulty.price(group[1][part][next])
			if best != "" and best_price <= spare / 2 and GameState.pay(int(best_price)):
				GameState.run[group[2]][best] += 1
				spare -= int(best_price)
		for kind in Wardrobe.KINDS:
			var place: String = PLACE_OF[kind]
			var tier := Wardrobe.tier(kind) + 1
			if visited.has(place) or not GameState.unlocked(place) or tier >= Wardrobe.prices(kind).size():
				continue
			var id := Wardrobe.cheapest(kind, tier)
			var price := Wardrobe.price_of(kind, id)
			if price <= spare * 0.6 and Wardrobe.wear(kind, id):
				spare -= price
	_evening_food()
	if style["extras"]:
		_furnish()
	if style["cars"]:
		var next: int = int(GameState.run["car"]) + 1
		if GameState.unlocked("cars") and next < Balance.CAR_PRICES.size() \
				and Difficulty.price(Balance.CAR_PRICES[next]) <= int(GameState.run["money"]) - _reserve() \
				and GameState.pay(Difficulty.price(Balance.CAR_PRICES[next])):
			GameState.run["car"] = next
	if style["kill"] and GameState.unlocked("alley") and int(GameState.run["suspicion"]) < 15 \
			and Suspicion.can_eliminate(GameState.level()):
		var targets := Suspicion.targets(GameState.level())
		var wanted: Array = targets.filter(func(person): return Suspicion.reward(person) > 0)
		if not wanted.is_empty():
			Suspicion.plan(wanted.back())


## Dinner is eaten when the next morning would be hungry; medicines when money allows.
func _evening_food() -> void:
	var spare := int(GameState.run["money"]) - _reserve()
	var price := DayEffects.dinner_price()
	if style.get("starve", false):
		return
	if GameState.unlocked("food") and (DayEffects.morning_satiety() < 75.0 and spare >= price \
			or style["extras"] and spare >= price * 10):
		DayEffects.buy_dinner()
	if not style["extras"] or not GameState.unlocked("pharmacy"):
		return
	for id in ["energizer", "vitamins", "sedative"]:
		spare = int(GameState.run["money"]) - _reserve()
		if spare >= DayEffects.med_price(id) * 8 and randf() < 0.35:
			DayEffects.buy_med(id)


## A hungry hero walks to the kitchen corner: a snack if there is money, else the free water.
func _bite() -> bool:
	if style.get("starve", false) or DayEffects.satiety() >= float(Balance.FATIGUE_BELOW[0]):
		return false
	var snack := DayEffects.snacks_left() > 0 and GameState.can_pay(DayEffects.snack_price())
	if not snack and bool(GameState.run.get("water", false)):
		return false
	var corner := _object_cell("cooler" if not map.cells_of("cooler").is_empty() else "coffee")
	if corner == Vector2i.ZERO:
		return false
	_walk_to(corner)
	if snack:
		DayEffects.buy_snack()
	else:
		DayEffects.drink_water()
	_pass_time(float(skill["react"]))
	return true


## The own office: a station now and then, a larger room when the money is far to spare.
func _furnish() -> void:
	var spare := int(GameState.run["money"]) - _reserve()
	for id in ["sort_table", "printer", "phone", "coffee", "copier", "stamp_desk"]:
		if Cabinet.stations().has(id) or Cabinet.station_price(id) > spare / 3:
			continue
		if Cabinet.stations().size() >= Cabinet.slots():
			if Cabinet.upgrade_price() > spare / 3 or not Cabinet.upgrade():
				return
		Cabinet.install(id)
		return


## The assistant is hired while his wage can be paid and sent home when it cannot.
func _staff_the_desk() -> void:
	if level < Balance.ASSISTANT_FROM_LEVEL or not style.get("helper", true) or Cabinet.locked():
		Cabinet.dismiss()
		return
	if not Cabinet.hired() or not Cabinet.wage_paid_today():
		Cabinet.hire()


## Hands the assistant what he can make in time and what costs the hero the most.
func _delegate() -> void:
	if not helper:
		return
	stub.player.pos = pos
	while not helper.is_full():
		var back: Array = helper.backlog(stub)
		var best: Dictionary = {}
		var best_gain := -INF
		for task in manager.delegatable():
			var from := "hero" if manager.active.has(task) else str(task["giver"])
			var need: float = back[0] + helper.estimate(task, back[1], from, stub)[0]
			if need * 1.08 > float(task["time_left"]):
				continue
			var mine := _need(task, map.cell_of(pos))
			if from == "hero" and mine < need * 0.6:
				continue   # the hero is much quicker with it
			var gain := mine - need * 0.5 + (4.0 if from != "hero" else 0.0)
			if gain > best_gain:
				best_gain = gain
				best = task
		if best.is_empty():
			return
		var giver := "hero" if manager.active.has(best) else str(best["giver"])
		manager.delegate(best)
		helper.accept(best, giver)


# ---------------------------------------------------------------- one day

func day(at_level: int) -> Dictionary:
	level = at_level
	var floor_id := GameState.position_floor(level)
	_staff_the_desk()
	_floor_key = "%s:%d:%d:%s" % [floor_id, int(GameState.run["seed"]), Cabinet.level(), Cabinet.stations()]
	if not _path_cache.has(_floor_key):
		_path_cache[_floor_key] = {}
	map = FloorMap.new()
	map.load_floor(floor_id)
	var staff_key := "%d:%d" % [level, int(GameState.run["seed"])]
	if not _staff.has(staff_key):
		_staff[staff_key] = Staff.list(level)
	var dead: Array = GameState.run["dead"]
	var people: Array = _staff[staff_key].filter(func(person): return not dead.has(person["id"]))
	helper = null
	_objects = {}
	cells = {}
	for person in people:
		cells[person["id"]] = person["cell"]
		if person["spot"] != "walk":
			map.block(person["cell"])
		if person["key"] and person["spot"] == "a":
			keys_cell = person["cell"]
	pos = map.center(map.spawn)
	elapsed = 0.0
	_debt = 0.0
	manager = TaskManager.new()
	manager.setup(level, people)
	if Cabinet.assistant_works(level):
		stub = Stub.new()
		stub.sim = self
		stub.map = map
		stub.tasks = manager
		helper = Assistant.new()
		helper.create(map.free_neighbours(map.spawn)[0], map, level)
	lunch = Lunch.new()
	lunch.level = level
	_hire_thieves()
	var money_before: int = GameState.run["money"]
	var goes_to_lunch := randf() >= float(skill["skip_lunch"])
	var went := false
	# the colleagues are served one after another: a player who waits comes when they are done
	var opens: float = _seconds_of(Balance.LUNCH_START)
	var rush: float = people.size() * Balance.LUNCH_SERVE_SECONDS + 3.0
	var goes_at: float = opens + (maxf(0.0, rush - 5.0) if skill["waits_queue"] else randf_range(0.0, 6.0))
	goes_at = minf(goes_at, _seconds_of(Balance.LUNCH_END) - 6.0)
	while elapsed < Balance.DAY_SECONDS:
		if _debt > 0.0:
			var owed := _debt
			_debt = 0.0
			_pass_time(owed)
			continue
		if _bite():
			continue
		_delegate()
		var choice := _choose()
		# lunch is next when its time has come, or when one more piece of work would miss it
		if lunch.applies() and goes_to_lunch and not went and elapsed >= opens 				and (elapsed >= goes_at or elapsed + _action_seconds(choice) > _seconds_of(Balance.LUNCH_END) - 4.0):
			went = true
			_walk_to(_object_cell("cafeteria"))
			if lunch.is_open(_clock()):
				lunch.queued = true  # who stands in the line is served
				_pass_time(maxf(1.0, opens + rush - elapsed))
				_eat()
			continue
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
	var late := manager.late
	var appeared := manager.appeared
	lunch.miss()
	var summary := manager.finish_day()
	# the day's earnings: the intern is paid only here
	var pay: int = summary["pay"]
	return {"appeared": appeared, "done": done, "late": late, "pay": pay, "rush": manager.rushes.duplicate(),
		"spent": money_before + pay - int(GameState.run["money"]), "quota": 1.0 if summary["quota_met"] else 0.0}


## How long the next walk and the work at its end take.
func _action_seconds(choice: Dictionary) -> float:
	if choice.is_empty():
		return 0.5
	var here := map.cell_of(pos)
	if choice.has("offer"):
		return _seconds(here, cells[choice["offer"]["giver"]]) + float(skill["react"])
	var step := manager.step_of(choice["task"])
	var target: Vector2i = cells[step["person"]] if step.has("person") else _object_cell(step["object"])
	return _seconds(here, target) + float(skill["react"]) + _game_seconds(step.get("game", ""))


func _eat() -> void:
	var spare := int(GameState.run["money"]) - _reserve()
	var meal := "tea"
	var good := Lunch.cost("good")
	if style["meal"] == "glutton" and Wardrobe.has_watch() and GameState.can_pay(good):
		meal = "good"
	elif style["meal"] == "good" and Wardrobe.has_watch() and spare >= good:
		meal = "good"
	elif style["meal"] != "tea" and GameState.can_pay(Lunch.cost("cheap")):
		meal = "cheap"
	lunch.eat(meal, _clock())
	if not lunch.eaten:
		return
	# the game at the counter: the dishes slide by, the tray takes its own
	var dishes: int = (Balance.LUNCH_DISHES[meal] as Array).size() + Balance.LUNCH_GAME_DECOYS
	_pass_time(dishes * Balance.LUNCH_GAME_GAP + 420.0 / Balance.LUNCH_GAME_SPEED)
	lunch.reward(clampf(float(skill["tray"]) + randf_range(-0.2, 0.2), 0.0, 1.0))
	lunch.queued = false


## The second of the day at which the clock shows these minutes.
func _seconds_of(minutes: int) -> float:
	return Balance.DAY_SECONDS * (minutes - Balance.DAY_START) / float(Balance.DAY_END - Balance.DAY_START)


func _clock() -> int:
	return int(lerpf(Balance.DAY_START, Balance.DAY_END, clampf(elapsed / Balance.DAY_SECONDS, 0.0, 1.0)))


func _pass_time(seconds: float) -> void:
	while seconds > 0.001 and elapsed < Balance.DAY_SECONDS:
		var delta := minf(STEP, seconds)
		seconds -= delta
		delta *= DayEffects.time_mult()
		elapsed += delta
		DayEffects.drain(delta / Balance.DAY_SECONDS, level)
		manager.update(delta)
		if helper:
			stub.player.pos = pos
			helper.work(delta / DayEffects.time_mult(), stub)
		_thieves_work()
		lunch.update(_clock())


# ---------------------------------------------------------------- thieves

## The same times as in thieves.gd; the walk to the loot is estimated.
func _hire_thieves() -> void:
	thieves = []
	var due: float = Balance.THIEF_FIRST_TRY[level] + randf() * Balance.THIEF_RANDOM_DELAY
	for _i in Thieves.count(level):
		# a quiet day (scripts/day_events.gd) keeps them away from the hero's work
		thieves.append({"due": due, "start": -1.0, "end": 0.0, "done": not DayEvents.thieves_out(), "seen": false, "kind": ""})
		due += Balance.THIEF_PAUSE[level] + randf() * Balance.THIEF_RANDOM_DELAY


func _on_desk() -> Array:
	return manager.active.filter(func(task): return not task.get("carry", false) and not task.get("with_assistant", false))


func _available(kind: String) -> bool:
	if kind == "papers":
		return not _on_desk().is_empty()
	return not manager.last_done.is_empty() and manager.done > 0


func _thieves_work() -> void:
	var busy := thieves.any(func(thief): return thief["start"] >= 0.0 and not thief["done"])
	for thief in thieves:
		if thief["done"]:
			continue
		if thief["start"] < 0.0:
			if busy or elapsed < thief["due"]:
				continue
			var kinds: Array = ["papers", "credit"].filter(_available)
			if kinds.is_empty():
				thief["due"] = elapsed + Balance.THIEF_RETRY
				continue
			thief["kind"] = kinds.pick_random()
			var walk: float = randf_range(3.0, 7.0) * 32.0 / float(Balance.THIEF_SPEED[level])
			if float(Balance.THIEF_SAFE_DISTANCE[level]) > 0.0:
				walk += randf() * Balance.THIEF_PATIENCE * float(Balance.THIEF_SAFE_DISTANCE[level]) / 240.0
			thief["start"] = elapsed + walk
			thief["seen"] = false
			busy = true
			continue
		if elapsed < thief["start"]:
			continue
		if not _available(thief["kind"]):
			thief["start"] = -1.0
			thief["due"] = elapsed + Balance.THIEF_RETRY
			continue
		if not thief["seen"]:
			thief["seen"] = true
			var loot: Vector2i = keys_cell if thief["kind"] == "credit" else map.cells_of("my_desk")[0]
			var need: float = float(skill["react"]) + _seconds(map.cell_of(pos), loot) * randf_range(0.9, 1.3)
			if randf() < float(skill["notice"]) and need <= float(Balance.THIEF_STEAL_TIME[level]):
				caught += 1
				thief["done"] = true
				_debt += need * 1.5  # there and a part of the way back
				continue
			thief["end"] = elapsed + Balance.THIEF_STEAL_TIME[level]
		if elapsed >= thief["end"]:
			_steal(thief)


func _steal(thief: Dictionary) -> void:
	thief["done"] = true
	robbed += 1
	if thief["kind"] == "papers":
		var task: Dictionary = _on_desk().pick_random()
		manager.active.erase(task)
		var fine := roundi(task["pay"] * Balance.THIEF_PAPERS_MONEY)
		if level == 0:
			manager.ledger = maxi(0, manager.ledger - fine)
		else:
			manager.earned = maxi(0, manager.earned - fine)
			GameState.add_money(-fine)
	else:
		manager.take_credit()
	GameState.add_rep(-int(Balance.THIEF_REP_LOSS[level]))


# ---------------------------------------------------------------- walking and work

## Cells walked from a point to a target and the point where the walk ends.
func _path(from: Vector2i, target: Vector2i) -> Array:
	var cache: Dictionary = _path_cache[_floor_key]
	var key := [from, target]
	if not cache.has(key):
		var path := map.path_to(from, target)
		var end := from if path.is_empty() else map.cell_of(path[path.size() - 1])
		cache[key] = [maxi(0, path.size() - 1), end]
	return cache[key]


func _seconds(from: Vector2i, target: Vector2i) -> float:
	return _path(from, target)[0] * 32.0 / (Balance.PLAYER_SPEED * DayEffects.speed_mult()) * float(skill["walk"])


func _walk_to(target: Vector2i) -> void:
	var from := map.cell_of(pos)
	# real walks vary: wrong turns, looking for the arrow
	_pass_time(_seconds(from, target) * randf_range(0.85, 1.5) + float(skill["react"]) * randf_range(0.6, 1.6))
	pos = map.center(_path(from, target)[1])


func _object_cell(object: String, from: Variant = null) -> Vector2i:
	var start: Vector2i = map.cell_of(pos) if from == null else from
	var best := Vector2i.ZERO
	var best_length := INF
	if not _objects.has(object):
		_objects[object] = map.cells_of(object).filter(func(cell): return not map.free_neighbours(cell).is_empty())
	for cell in _objects[object]:
		var length: int = _path(start, cell)[0]
		if length < best_length:
			best_length = length
			best = cell
	return best


func _game_seconds(game: String) -> float:
	match game:
		"sort":
			return int(Balance.SORT_DOCUMENTS[level]) * float(skill["doc"])
		"file":
			return int(Balance.FILE_DOCUMENTS[level]) * float(skill["file"])
		"copier":
			return float(skill["place"]) + float(skill["count"]) \
				+ float(Balance.COPIER_SECONDS[level]) * DayEffects.work_mult() + 0.7
		"report":
			return int(Balance.REPORT_KEYS[level]) * float(skill["key"]) \
				+ int(Balance.REPORT_DIGITS[level]) * float(skill["digit"])
		"stamp":
			return int(Balance.STAMP_DOCUMENTS[level]) * float(skill["stamp"])
		"phone":
			return 0.6 + int(Balance.PHONE_CALLS[level]) * float(skill["call"])
		"coffee":
			return float(skill["coffee"])
		"paper":
			return float(skill["paper"])
		"jam":
			return int(Balance.JAM_PULLS[level]) * float(skill["jam"])
		"meeting":
			# a narrower or faster zone costs more attempts
			return int(Balance.MEETING_HITS[level]) * float(skill["hit"]) * sqrt(0.24 / float(Balance.MEETING_ZONE[level])) \
				* sqrt(float(Balance.MEETING_SPEED[level]) / 0.75)
		"contract":
			return int(Balance.CONTRACT_CLAUSES[level]) * float(skill["clause"]) \
				+ int(Balance.CONTRACT_STROKES[level]) * float(skill["key"])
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
	var game: String = step.get("game", "")
	_pass_time(_game_seconds(game))
	if not manager.active.has(task) or elapsed >= Balance.DAY_SECONDS:
		return
	var quality := -1.0
	if game != "" and game != "decision":
		var roll := randf()
		quality = 1.0 if roll < skill["great"] else 0.7 if roll < skill["great"] + skill["good"] else 0.2
	manager.advance(task, quality)


## What an attentive person would do next: the most urgent task that can still be made,
## or pick up one more assignment if it fits.
func _choose() -> Dictionary:
	var here := map.cell_of(pos)
	var urgent: Dictionary = {}
	var urgent_slack := INF
	var queued := 0.0
	var fallback: Dictionary = {}
	for task in manager.active:
		if task.get("with_assistant", false):
			continue
		var need := _need(task, here)
		var slack: float = task["time_left"] - need
		if slack >= -0.5:
			queued += need
			if slack < urgent_slack:
				urgent_slack = slack
				urgent = task
		else:
			fallback = task
	if manager.hero_count() < mini(int(skill["hold"]), Balance.MAX_ACTIVE):
		var best: Dictionary = {}
		var best_score := INF
		for offer in manager.offers:
			var walk: float = _seconds(here, cells[offer["giver"]]) + float(skill["react"])
			var need := _need(offer, _path(here, cells[offer["giver"]])[1])
			if walk * 0.3 + need + queued * 0.6 > offer["time"] * 0.95:
				continue
			if not urgent.is_empty() and walk > urgent_slack * 0.7:
				continue
			var score := walk + need * 0.5
			if offer.get("rush", false):   # the same work pays more: worth a longer walk
				score /= Balance.RUSH_REWARD_MULT
			if score < best_score:
				best_score = score
				best = offer
		if not best.is_empty() and (urgent.is_empty() or best_score < 9.0):
			return {"offer": best}
	if not urgent.is_empty():
		return {"task": urgent}
	if not fallback.is_empty():
		return {"task": fallback}
	return {}
