extends RefCounted
## What food, medicine and hunger do to one working day. Everything is kept in the run:
## "meds_bought" and "dinner" are tonight's purchases, "meds" (id -> strength), "fatigue" and
## "fed" are what is active today, "med_gap" counts the days without any medicine, "hunger"
## the days in a row without lunch, "lunch_today" what became of today's lunch.

const Difficulty := preload("res://scripts/difficulty.gd")
const MEDS := ["sedative", "energizer", "vitamins"]
const EATEN := "eaten"
const MISSED := "missed"


## How fast the hero walks, as a share of the usual speed.
static func speed_mult() -> float:
	var result := 1.0 + Balance.ENERGIZER_SPEED * strength("energizer")
	result *= float(Balance.TIRED_SPEED[fatigue()])
	if fed():
		result *= Balance.DINNER_SPEED
	return result


## How fast the working day and the deadlines run.
static func time_mult() -> float:
	return 1.0 - Balance.SEDATIVE_SLOW * strength("sedative")


## How long the waiting parts of work take (copier, coffee machine), as a share of the usual.
static func work_mult() -> float:
	return 1.0 - Balance.VITAMINS_WORK * strength("vitamins")


## The hero had lunch today.
static func lunch_eaten() -> void:
	GameState.run["lunch_today"] = EATEN


## The hero went without lunch today.
static func lunch_missed() -> void:
	GameState.run["lunch_today"] = MISSED


# ---------------------------------------------------------------- today

## The strength of a medicine active today: 0 none, 1 a usual dose, more after a break.
static func strength(id: String) -> float:
	return float((GameState.run.get("meds", {}) as Dictionary).get(id, 0.0))


## 0 none, 1 tired, 2 strongly tired.
static func fatigue() -> int:
	return clampi(int(GameState.run.get("fatigue", 0)), 0, Balance.TIRED_SPEED.size() - 1)


## A dinner of a hero who was not tired: a little faster today.
static func fed() -> bool:
	return bool(GameState.run.get("fed", false))


## Everything active today, for the interface: {"id", "good", "strong"}. Ids are those of
## the medicines, "tired1", "tired2" and "fed".
static func active() -> Array:
	var result: Array = []
	for id in MEDS:
		if strength(id) > 0.0:
			result.append({"id": id, "good": true, "strong": strength(id) > 1.0})
	if fatigue() > 0:
		result.append({"id": "tired%d" % fatigue(), "good": false, "strong": fatigue() > 1})
	if fed():
		result.append({"id": "fed", "good": true, "strong": false})
	return result


# ---------------------------------------------------------------- the evening

static func med_price(id: String) -> int:
	return Difficulty.price(int(Balance.MED_PRICES[id]))


static func dinner_price() -> int:
	return Difficulty.price(Balance.DINNER_COST)


static func bought(id: String) -> bool:
	return (GameState.run.get("meds_bought", []) as Array).has(id)


## Days without any medicine as they will count tomorrow morning.
static func next_med_gap() -> int:
	if not (GameState.run.get("meds", {}) as Dictionary).is_empty():
		return 0
	return int(GameState.run.get("med_gap", 0)) + 1


## The strength of whatever is bought tonight.
static func next_strength() -> float:
	return Balance.MED_BOOST if next_med_gap() >= Balance.MED_BOOST_AFTER else 1.0


## Buys one pack for tomorrow. One of each at most.
static func buy_med(id: String) -> bool:
	if not id in MEDS or bought(id) or not GameState.pay(med_price(id)):
		return false
	GameState.run["meds_bought"].append(id)
	return true


static func buy_dinner() -> bool:
	if GameState.run.get("dinner", false) or not GameState.pay(dinner_price()):
		return false
	GameState.run["dinner"] = true
	return true


## Days in a row without lunch, today counted in. A floor without lunch (and a day nothing
## was said about it) ends the row.
static func hunger_after_today() -> int:
	if str(GameState.run.get("lunch_today", "")) != MISSED:
		return 0
	return mini(int(GameState.run.get("hunger", 0)) + 1, Balance.TIRED_SPEED.size() - 1)


## Tomorrow's tiredness: dinner takes one step of it away.
static func fatigue_tomorrow(with_dinner: bool) -> int:
	return maxi(0, hunger_after_today() - (1 if with_dinner else 0))


## Dinner of a hero who would not be tired anyway: a small bonus.
static func fed_tomorrow(with_dinner: bool) -> bool:
	return with_dinner and hunger_after_today() == 0


## The night passes: tonight's purchases become tomorrow's effects, yesterday's wear off.
static func next_day() -> void:
	var run: Dictionary = GameState.run
	var gap := next_med_gap()
	var power := next_strength()
	var streak := hunger_after_today()
	var dinner: bool = run.get("dinner", false)
	run["fatigue"] = fatigue_tomorrow(dinner)
	run["fed"] = fed_tomorrow(dinner)
	var taken := {}
	for id in run.get("meds_bought", []):
		taken[id] = power
	run["meds"] = taken
	run["med_gap"] = gap
	run["hunger"] = streak
	run["meds_bought"] = []
	run["dinner"] = false
	run["lunch_today"] = ""


## Puts the fields of a loaded run into their ranges.
static func repair(run: Dictionary) -> void:
	var bought_list: Array = []
	for id in run["meds_bought"]:
		if id is String and id in MEDS and not bought_list.has(id):
			bought_list.append(id)
	run["meds_bought"] = bought_list
	var meds := {}
	for id in run["meds"]:
		var value: Variant = run["meds"][id]
		if id in MEDS and (value is float or value is int) and float(value) > 0.0:
			meds[id] = clampf(float(value), 1.0, maxf(1.0, Balance.MED_BOOST))
	run["meds"] = meds
	run["med_gap"] = maxi(0, int(run["med_gap"]))
	for key in ["hunger", "fatigue"]:
		run[key] = clampi(int(run[key]), 0, Balance.TIRED_SPEED.size() - 1)
	if not run["lunch_today"] in ["", EATEN, MISSED]:
		run["lunch_today"] = ""
