extends RefCounted
## Eliminating rivals and the suspicion it brings. Nothing violent is ever shown.

const Staff := preload("res://scripts/staff.gd")


## Is there still somebody the hero can get rid of on his floor?
static func can_eliminate(level: int) -> bool:
	return Staff.alive(level).size() > Balance.MIN_STAFF_ALIVE


## Key characters first, then the ordinary employees the hero gets on with worst.
static func targets(level: int) -> Array:
	var alive := Staff.alive(level)
	var keys := alive.filter(func(person): return person["key"])
	var others := alive.filter(func(person): return not person["key"])
	others.sort_custom(func(a, b):
		var first := GameState.relation(a["id"])
		var second := GameState.relation(b["id"])
		return first < second if first != second else str(a["id"]) < str(b["id"]))
	return keys + others.slice(0, Balance.ALLEY_OTHER_TARGETS)


## How much suspicion the disappearance of this person brings. Depends on past
## interactions with them, on reputation and on how many went missing before.
static func gain(info: Dictionary) -> int:
	var relation := GameState.relation(info["id"])
	var amount := float(Balance.KILL_BASE)
	amount += Balance.KILL_PER_PREVIOUS * int(GameState.run["counters"]["kills"])
	if relation < 0:
		amount += -relation * Balance.KILL_PER_BAD_REL
	else:
		amount -= relation * Balance.KILL_PER_GOOD_REL
	if info["key"]:
		amount += Balance.KILL_KEY_EXTRA
	amount -= Balance.KILL_REP_SHIELD * GameState.progress()
	return maxi(Balance.KILL_MIN, roundi(amount))


## A short remark shown beside a name in the alley (who the target is to the hero), or "".
static func note(_info: Dictionary) -> String:
	return ""


## Chosen in the evening, announced the next morning.
static func plan(info: Dictionary) -> void:
	GameState.run["pending_kill"] = info["id"]


## Morning announcement. Returns the news as [text key, values] (GameState.write_news).
static func resolve() -> Array:
	var id: String = GameState.run["pending_kill"]
	if id.is_empty():
		return []
	GameState.run["pending_kill"] = ""
	var info := Staff.find(id)
	if info.is_empty() or GameState.run["dead"].has(id):
		return []  # a save may name somebody who is not there any more
	var amount := gain(info)
	GameState.run["dead"].append(id)
	GameState.count("kills")
	GameState.add_suspicion(amount)
	GameState.add_rep(Balance.KILL_REWARD_REP_KEY if info["key"] else Balance.KILL_REWARD_REP)
	var line := "morning.murder_f" if info["female"] else "morning.murder"
	return [[line, {"person": id}], ["morning.suspicion_up", {"n": amount}]]
