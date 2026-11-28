extends RefCounted
## The letter from the boss: whether one comes this morning and what it is about. Every reason
## adds its own share to the chance of a letter, and the content is drawn from the same
## shares. The decision is kept in run["letter"] and saved with the morning.

const Difficulty := preload("res://scripts/difficulty.gd")
const Grooming := preload("res://scripts/grooming.gd")
const REASONS := ["rumors", "deadlines", "lunches", "missing", "untidy", "praise", "routine"]


## What happened since the last letter (run["letter_mark"] holds the counters of that day).
static func since_last(run: Dictionary, counter: String) -> int:
	return maxi(0, int(run["counters"][counter]) - int(run["letter_mark"].get(counter, 0)))


## 0..1 from the current position to the next one.
static func progress(run: Dictionary) -> float:
	var level := int(run["level"])
	if level >= GameState.positions.size() - 1:
		return 1.0
	var from := GameState.threshold(level)
	var to := GameState.threshold(level + 1)
	return clampf(float(int(run["rep"]) - from) / maxf(1.0, to - from), 0.0, 1.0)


## Share of the chance that each reason brings today.
static func weights(run: Dictionary) -> Dictionary:
	var suspicion := clampf(float(run["suspicion"]) / Balance.SUSPICION_MAX, 0.0, 1.0)
	var standing := progress(run)
	var kills := int(run["counters"]["kills"])
	var late := since_last(run, "late") + since_last(run, "failed")
	return {
		"rumors": Balance.LETTER_SUSPICION * suspicion * suspicion * (1.0 - Balance.LETTER_REP_SHIELD * standing),
		"deadlines": minf(Balance.LETTER_LATE_MAX, late * Balance.LETTER_PER_LATE),
		"lunches": minf(Balance.LETTER_LUNCH_MAX, since_last(run, "missed_lunch") * Balance.LETTER_PER_MISSED_LUNCH),
		"missing": minf(Balance.LETTER_KILLS_MAX, kills * Balance.LETTER_PER_KILL
			+ since_last(run, "kills") * Balance.LETTER_PER_NEW_KILL),
		"untidy": 0.0 if Grooming.overdue(run) == 0 else minf(Balance.LETTER_UNTIDY_MAX,
			Balance.LETTER_UNTIDY + (Grooming.overdue(run) - 1) * Balance.LETTER_UNTIDY_PER_DAY),
		"praise": Balance.LETTER_PRAISE * standing * (1.0 - suspicion),
		"routine": Balance.LETTER_ROUTINE,
	}


## Is the boss allowed to write this morning at all?
static func possible(run: Dictionary) -> bool:
	var last := int(run["letter_day"])
	return int(run["day"]) >= Balance.LETTER_FIRST_DAY \
		and (last == 0 or int(run["day"]) - last >= Balance.LETTER_PAUSE_DAYS)


## Chance of a letter this morning, 0..1.
static func chance(run: Dictionary) -> float:
	if not possible(run):
		return 0.0
	var total := 0.0
	for weight in weights(run).values():
		total += weight
	return minf(Balance.LETTER_MAX_CHANCE, total * Difficulty.value("letter", str(run.get("difficulty", ""))))


## The reason of the letter, or "" if none comes. Both rolls are random numbers 0..1.
static func pick(run: Dictionary, arrival_roll: float, reason_roll: float) -> String:
	if arrival_roll >= chance(run):
		return ""
	var all := weights(run)
	var total := 0.0
	for reason in REASONS:
		total += all[reason]
	var edge := 0.0
	for reason in REASONS:
		edge += all[reason] / total
		if reason_roll < edge:
			return reason
	return "routine"


## Called once every new morning.
static func deliver(run: Dictionary) -> void:
	if not run["letter"].is_empty():
		return
	var reason := pick(run, randf(), randf())
	if reason != "":
		run["letter"] = {"reason": reason}


## The letter has been answered: from now on only new misdeeds count.
static func close(run: Dictionary) -> void:
	run["letter"] = {}
	run["letter_day"] = int(run["day"])
	for counter in run["letter_mark"]:
		run["letter_mark"][counter] = int(run["counters"][counter])
