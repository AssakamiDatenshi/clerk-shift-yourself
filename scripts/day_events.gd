extends RefCounted
## Events of the day: a morning may bring one of Balance.DAY_EVENTS for that working day only
## (from the level Balance.DAY_EVENT_FROM_LEVEL and the day DAY_EVENT_FROM_DAY, never two
## mornings in a row). It is chosen in GameState.start_new_day and kept in run["event"], ""
## on an ordinary day; the morning save holds it, so quitting cannot reroll it. The morning
## news announces it, the side panel of the office reminds of it, scripts/task_manager.gd and
## thieves.gd (and the balance simulator) read the effects below.

const NONE := ""


## A known event id, or "".
static func valid(id: Variant) -> String:
	return str(id) if id is String and Balance.DAY_EVENTS.has(id) else NONE


## Can the event change anything on this floor?
static func possible(id: String, level: int) -> bool:
	var rules: Dictionary = Balance.DAY_EVENTS[id]
	if rules.has("no_tasks"):
		var tasks: Array = Balance.LEVEL_TASKS[level]
		return tasks.any(func(type): return not type in rules["no_tasks"]) \
			and tasks.any(func(type): return type in rules["no_tasks"])
	if rules.has("thieves"):
		return int(Balance.THIEF_COUNT[level]) > 0
	return true


## The event of a new morning. roll decides whether there is one, choice which one (both 0..1).
static func choose(level: int, day: int, previous: String, roll: float, choice: float) -> String:
	if level < Balance.DAY_EVENT_FROM_LEVEL or day < Balance.DAY_EVENT_FROM_DAY \
			or valid(previous) != NONE or roll >= Balance.DAY_EVENT_CHANCE:
		return NONE
	var pool: Array = Balance.DAY_EVENTS.keys().filter(func(id): return possible(id, level))
	var total := 0.0
	for id in pool:
		total += float(Balance.DAY_EVENTS[id].get("weight", 1.0))
	var left := choice * total
	for id in pool:
		left -= float(Balance.DAY_EVENTS[id].get("weight", 1.0))
		if left < 0.0:
			return id
	return NONE if pool.is_empty() else str(pool.back())


## Called by GameState.start_new_day after the day number has grown: today's event, and its
## announcement among the morning news.
static func next_day(run: Dictionary, news: Array) -> void:
	var id := choose(int(run["level"]), int(run["day"]), valid(run.get("event", NONE)), randf(), randf())
	run["event"] = id
	if id != NONE:
		news.push_front(["event.%s.news" % id, args(id)])


## A save read from disk keeps only a known event.
static func repair(run: Dictionary) -> void:
	run["event"] = valid(run.get("event", NONE))


## Today's event: none below its level (a demotion the same morning switches it off).
static func current() -> String:
	if GameState.level() < Balance.DAY_EVENT_FROM_LEVEL:
		return NONE
	return valid(GameState.run.get("event", NONE))


static func value(key: String, default: Variant) -> Variant:
	var id := current()
	return default if id == NONE else Balance.DAY_EVENTS[id].get(key, default)


## Money for an assignment, as a share of the usual.
static func pay_mult() -> float:
	return float(value("pay", 1.0))


## Reputation for an assignment, as a share of the usual.
static func rep_mult() -> float:
	return float(value("rep", 1.0))


## The reputation lost for a late assignment, as a share of the usual.
static func late_mult() -> float:
	return float(value("late", 1.0))


## How many times more often offers come.
static func offer_mult() -> float:
	return maxf(0.1, float(value("offers", 1.0)))


## May an assignment of this type be offered today?
static func allows(type: String) -> bool:
	return not type in (value("no_tasks", []) as Array)


## Do the work thieves go for the hero's work today?
static func thieves_out() -> bool:
	return bool(value("thieves", true))


## The numbers the texts of an event mention: n percent more, k times the fine.
static func args(id: String) -> Dictionary:
	var rules: Dictionary = Balance.DAY_EVENTS[id]
	var result := {}
	for key in ["pay", "rep", "offers"]:
		if rules.has(key):
			result["n"] = roundi((float(rules[key]) - 1.0) * 100.0)
			break
	if rules.has("late"):
		var times := float(rules["late"])
		result["k"] = str(roundi(times)) if is_equal_approx(times, roundf(times)) else String.num(times, 2)
	return result


## The reminder in the side panel of the office, "" on an ordinary day.
static func status_line() -> String:
	var id := current()
	return "" if id == NONE else Texts.t("event.%s.hud" % id, args(id))
