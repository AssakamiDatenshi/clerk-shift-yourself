extends RefCounted
## Eliminating rivals and thieves: who may be chosen, the suspicion it brings and the
## reputation it frees. What is seen of it in the evening is the scene of scripts/reprisal.gd.

const Staff := preload("res://scripts/staff.gd")
const Thieves := preload("res://scripts/thieves.gd")


## Is there still somebody the hero can get rid of on his floor?
static func can_eliminate(level: int) -> bool:
	return Staff.alive(level).size() > Balance.MIN_STAFF_ALIVE


## Key characters first, then the thieves the hero has seen at work, then the ordinary
## employees the hero gets on with worst.
static func targets(level: int) -> Array:
	var alive := Staff.alive(level)
	var keys := alive.filter(func(person): return person["key"])
	var thieves := alive.filter(func(person): return known_thief(person["id"]))
	var others := alive.filter(func(person): return not person["key"] and not known_thief(person["id"]))
	others.sort_custom(func(a, b):
		var first := GameState.relation(a["id"])
		var second := GameState.relation(b["id"])
		return first < second if first != second else str(a["id"]) < str(b["id"]))
	return keys + thieves + others.slice(0, Balance.ALLEY_OTHER_TARGETS)


## Has the hero seen this person steal?
static func known_thief(id: String) -> bool:
	return (GameState.run.get("known_thieves", []) as Array).has(id)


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


## Reputation the disappearance brings (before the bonuses of status): a rival who holds a
## place or a thief frees it, a random colleague does not.
static func reward(info: Dictionary) -> int:
	if info["key"]:
		return Balance.KILL_REWARD_REP_KEY
	return Balance.KILL_REWARD_REP_THIEF if Thieves.is_thief(info["id"]) else 0


## A short remark shown beside a name in the alley (who the target is to the hero), or "".
## A thief is named as one only after the hero has seen him at work.
static func note(info: Dictionary) -> String:
	if info["key"]:
		return Texts.t("alley.note_rival")
	return Texts.t("alley.note_thief") if known_thief(info["id"]) else ""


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
	var freed := reward(info)
	GameState.run["dead"].append(id)
	GameState.count("kills")
	GameState.add_suspicion(amount)
	var rep := GameState.add_rep(freed) if freed > 0 else 0
	var line := "morning.murder_f" if info["female"] else "morning.murder"
	var result: Array = ["morning.suspicion_up", {"n": amount}]
	if rep > 0:
		result = ["morning.kill_result", {"n": amount, "rep": rep}]
	return [[line, {"person": id}], result]
