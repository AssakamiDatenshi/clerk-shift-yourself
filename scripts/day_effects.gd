extends RefCounted
## Food, medicine and hunger. Everything is kept in the run: "satiety" falls during a working
## day and food brings it back; the lower it is the harder the tiredness. "snacks", "water" and
## "dinner" say what has been had today, "meds_bought" is tonight's purchase, "meds" (id ->
## strength) is active today, "med_gap" counts the days without any medicine, "lunch_today"
## what became of today's lunch.

const Difficulty := preload("res://scripts/difficulty.gd")
const Grooming := preload("res://scripts/grooming.gd")
const MEDS := ["sedative", "energizer", "vitamins"]
const EATEN := "eaten"
const MISSED := "missed"


static func satiety() -> float:
	return float(GameState.run.get("satiety", Balance.SATIETY_START))


## 0 fed, 1 hungry, 2 worn out, 3 exhausted.
static func fatigue_at(value: float) -> int:
	var stage := 0
	for edge in Balance.FATIGUE_BELOW:
		if value < float(edge):
			stage += 1
	return stage


static func fatigue() -> int:
	return fatigue_at(satiety())


## How fast the hero walks, as a share of the usual speed.
static func speed_mult() -> float:
	return (1.0 + Balance.ENERGIZER_SPEED * strength("energizer")) * float(Balance.TIRED_SPEED[fatigue()])


## How fast the working day runs.
static func time_mult() -> float:
	return (1.0 - Balance.SEDATIVE_SLOW * strength("sedative")) * float(Balance.TIRED_DAY[fatigue()])


## How long the waiting parts of work take (copier, coffee machine), as a share of the usual.
static func work_mult() -> float:
	return (1.0 - Balance.VITAMINS_WORK * strength("vitamins")) * float(Balance.TIRED_WORK[fatigue()])


## How fast the deadlines of the assignments run on top of the day itself.
static func deadline_mult() -> float:
	return float(Balance.TIRED_DEADLINE[fatigue()])


## The share of earned reputation that counts.
static func rep_mult() -> float:
	return float(Balance.TIRED_REP[fatigue()])


# ---------------------------------------------------------------- food

## What a whole working day on a floor takes away.
static func day_drain(level: int) -> float:
	return Balance.SATIETY_DAY_DRAIN * float(Balance.SATIETY_LEVEL_DRAIN[level]) * Difficulty.value("hunger")


## Called as the day goes on with the share of the day that has passed.
static func drain(day_share: float, level: int) -> void:
	GameState.run["satiety"] = maxf(0.0, satiety() - day_drain(level) * day_share)


## Eats something of Balance.FOOD. Returns how much satiety it really brought.
static func eat(food: String) -> int:
	var before := satiety()
	GameState.run["satiety"] = minf(Balance.SATIETY_MAX, before + float(Balance.FOOD[food]))
	return roundi(satiety() - before)


## The hero had lunch today: "tea", "cheap" or "good".
static func lunch_eaten(meal: String) -> int:
	GameState.run["lunch_today"] = EATEN
	return eat(meal)


## The hero went without lunch today.
static func lunch_missed() -> void:
	GameState.run["lunch_today"] = MISSED


static func snack_price() -> int:
	return Difficulty.price(Balance.SNACK_COST)


static func snacks_left() -> int:
	return maxi(0, Balance.SNACKS_PER_DAY - int(GameState.run.get("snacks", 0)))


static func buy_snack() -> bool:
	if snacks_left() <= 0 or not GameState.pay(snack_price()):
		return false
	GameState.run["snacks"] = int(GameState.run.get("snacks", 0)) + 1
	eat("snack")
	return true


## A glass of water: free, once a day.
static func drink_water() -> bool:
	if bool(GameState.run.get("water", false)):
		return false
	GameState.run["water"] = true
	eat("water")
	return true


# ---------------------------------------------------------------- today

## The strength of a medicine active today: 0 none, 1 a usual dose, more after a break.
static func strength(id: String) -> float:
	return float((GameState.run.get("meds", {}) as Dictionary).get(id, 0.0))


## Everything active today, for the interface: {"id", "good", "strong"}. Ids are those of the
## medicines, "tired1" to "tired3" and "untidy1", "untidy2".
static func active() -> Array:
	var result: Array = []
	for id in MEDS:
		if strength(id) > 0.0:
			result.append({"id": id, "good": true, "strong": strength(id) > 1.0})
	if fatigue() > 0:
		result.append({"id": "tired%d" % fatigue(), "good": false, "strong": fatigue() > 1})
	var shaggy := Grooming.stage()
	if shaggy > 0:
		result.append({"id": "untidy%d" % shaggy, "good": false, "strong": shaggy > 1})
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
	eat("dinner")
	return true


## The satiety the hero will wake up with if the evening ends as it is now, or (with_dinner)
## after one more dinner.
static func morning_satiety(with_dinner: bool = false) -> float:
	var value := satiety()
	if with_dinner and not bool(GameState.run.get("dinner", false)):
		value = minf(Balance.SATIETY_MAX, value + float(Balance.FOOD["dinner"]))
	return minf(Balance.SATIETY_MORNING_MAX, value + Balance.SATIETY_NIGHT)


## The night passes: tonight's medicines work tomorrow, yesterday's wear off.
static func next_day() -> void:
	var run: Dictionary = GameState.run
	var gap := next_med_gap()
	var power := next_strength()
	run["satiety"] = morning_satiety()
	var taken := {}
	for id in run.get("meds_bought", []):
		taken[id] = power
	run["meds"] = taken
	run["med_gap"] = gap
	run["meds_bought"] = []
	run["snacks"] = 0
	run["water"] = false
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
	run["satiety"] = clampf(float(run["satiety"]), 0.0, Balance.SATIETY_MAX)
	run["snacks"] = clampi(int(run["snacks"]), 0, Balance.SNACKS_PER_DAY)
	if not run["lunch_today"] in ["", EATEN, MISSED]:
		run["lunch_today"] = ""
