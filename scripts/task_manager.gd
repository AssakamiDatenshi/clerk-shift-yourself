extends RefCounted
## Assignments of one working day: offers, steps, deadlines, rewards.
## A step is {"person": id} (walk up to someone) or {"object": name, "game": name}; "carry"
## says the hero holds papers or a cup during it, "text" names its line in the list.

signal notify(text: String, good: bool)

const DayEffects := preload("res://scripts/day_effects.gd")
const DayEvents := preload("res://scripts/day_events.gd")
const FloorMap := preload("res://scripts/floor_map.gd")
const Cabinet := preload("res://scripts/cabinet.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
## Share of a deadline left when the line of a task turns red in the notepad and the hero
## hears that it is running out (once per task).
const URGENT := 0.35

var level := 0
var people: Array = []     # person info dictionaries present today (see staff.gd)
var offers: Array = []     # waiting to be taken, one per giver
var active: Array = []
var done := 0
var appeared := 0           # assignments that showed up today (for the balance simulator)
var rushes := [0, 0, 0]     # rush assignments today: offered, finished, late (for the bots)
var late := 0
var earned := 0            # money already paid today
var ledger := 0            # intern money, paid only if the quota is met
var offer_timer := 0.0
var objects: Dictionary = {}   # names of the things this floor has
var last_done: Dictionary = {}   # the task whose credit a thief may claim
var rush_chance := Balance.RUSH_CHANCE   # checks set it to 0 or 1
var _uid := 0
var _quiet := false   # the offers waiting at the start of the day come without a signal


func setup(at_level: int, present: Array) -> void:
	level = at_level
	people = present
	var map := FloorMap.new()
	map.load_floor(GameState.position_floor(level))
	objects = Cabinet.usable_objects(map)  # nothing behind the door of an unpaid office
	_quiet = true
	for _i in Balance.FIRST_OFFERS[level]:
		add_offer()
	_quiet = false
	offer_timer = offer_interval()


## Seconds between two new offers on this floor (a crunch day brings them more often).
func offer_interval() -> float:
	return float(Balance.OFFER_INTERVAL[level]) * Difficulty.value("offer_interval") / DayEvents.offer_mult()


func person(id: String) -> Dictionary:
	for info in people:
		if info["id"] == id:
			return info
	return {}


func update(delta: float) -> void:
	offer_timer -= delta
	if offer_timer <= 0.0:
		offer_timer = offer_interval()
		if offers.size() < int(Balance.MAX_OFFERS[level]):
			add_offer()
	for task in active.duplicate():
		_run_copier(task, delta)
		task["time_left"] -= delta * DayEffects.deadline_mult()
		if task["time_left"] <= 0.0:
			_fail(task)
		elif _running_out(task):
			task["hurried"] = true
			Sound.play("hurry")


## The hero's own task has just crossed into the red part of its deadline.
func _running_out(task: Dictionary) -> bool:
	return not task.get("hurried", false) and not task.get("with_assistant", false) 		and float(task["time_left"]) <= float(task["time"]) * URGENT


## The copier goes on working while the hero is somewhere else.
func _run_copier(task: Dictionary, delta: float) -> void:
	if copier_phase(task) != "wait":
		return
	var state: Dictionary = task["copier"]
	state["wait"] = float(state["wait"]) - delta / DayEffects.work_mult()
	if state["wait"] <= 0.0:
		state["phase"] = "take"
		Sound.play("done")
		notify.emit(Texts.t("work.copies_ready"), true)


## "place", "count", "wait" or "take" while the task is at the copier, otherwise "".
func copier_phase(task: Dictionary) -> String:
	if not task.has("copier") or step_of(task).get("game", "") != "copier":
		return ""
	return task["copier"]["phase"]


func _random_person(excluded: Array) -> String:
	var pool := people.filter(func(info): return not excluded.has(info["id"]))
	return "" if pool.is_empty() else str(pool.pick_random()["id"])


## Has this floor what an assignment of the type needs?
func possible(type: String) -> bool:
	for object in Balance.TASKS[type]["objects"]:
		if not objects.has(object):
			return false
	# papers are sorted at a sorting table or on the hero's desk: one of them must be at hand
	if type == "sort" and not objects.has("sort_table") and not objects.has("my_desk"):
		return false
	return not people.is_empty()


## Builds a new offer from a random person (or the given one). Only an offer of a random type
## may turn out a rush one: one of a given type (checks, bots) is always plain.
func add_offer(type: String = "", giver: String = "") -> Dictionary:
	var natural := type.is_empty()
	if giver.is_empty():
		var taken: Array = offers.map(func(offer): return offer["giver"])
		giver = _random_person(taken)
	if giver.is_empty():
		return {}
	if type.is_empty():
		var pool: Array = (Balance.LEVEL_TASKS[level] as Array).filter(possible).filter(func(type): return DayEvents.allows(type))
		if pool.is_empty():
			return {}
		type = pool.pick_random()
	var task := make_task(type, giver)
	if natural and rush_possible() and randf() < rush_chance:
		make_rush(task)
		rushes[0] += 1
	offers.append(task)
	appeared += 1
	if task.get("rush", false) and not _quiet:
		Sound.play("rush")
		notify.emit(Texts.t("work.rush_new", {"name": person(giver).get("name", "")}), true)
	return task


## May the next offer be a rush one: high enough on the ladder and none other going on.
func rush_possible() -> bool:
	return level >= Balance.RUSH_FROM_LEVEL and not (offers + active).any(
		func(task): return task.get("rush", false))


## A rush assignment: a shorter deadline for more money and reputation.
func make_rush(task: Dictionary) -> void:
	task["rush"] = true
	task["time"] = roundf(float(task["time"]) * Balance.RUSH_TIME_MULT)
	task["time_left"] = task["time"]
	task["pay"] = roundi(task["pay"] * Balance.RUSH_REWARD_MULT)
	task["rep"] = roundi(task["rep"] * Balance.RUSH_REWARD_MULT)


## One step: to a colleague or to a thing (then game names the mini-game, if any).
func _step(text: String, target: Dictionary, carry: bool, game: String = "") -> Dictionary:
	var step := {"text": text, "carry": carry}
	if not game.is_empty():
		step["game"] = game
	step.merge(target)
	return step


func make_task(type: String, giver: String) -> Dictionary:
	var rules: Dictionary = Balance.TASKS[type]
	var other := _random_person([giver])   # the colleague the assignment names
	if other.is_empty():
		other = giver
	var back := {"person": giver, "back": true}
	var subject := other
	var steps: Array = []
	match type:
		"deliver":
			steps = [_step("deliver", {"person": other}, true)]
		"sort":
			# without a sorting table the papers are sorted on the hero's own desk
			var table := "sort_table" if objects.is_empty() or objects.has("sort_table") else "my_desk"
			steps = [_step(table, {"object": table}, true, "sort"),
				_step("sort_archive", {"object": "shelf"}, true),
				_step("sort_deliver", {"person": other}, true)]
		"archive":
			steps = [_step("archive", {"object": "shelf"}, true, "file")]
		"copier":
			steps = [_step("copier", {"object": "copier"}, true, "copier"),
				_step("copies", {"person": other}, true)]
		"report":
			steps = [_step("report", {"object": "my_desk"}, false, "report"), _step("report_back", back, true)]
		"phone":
			steps = [_step("phone", {"object": "phone"}, false, "phone")]
		"coffee":
			subject = _coffee_drinker(giver, other)
			steps = [_step("coffee", {"object": "coffee"}, false, "coffee"),
				_step("coffee_to", {"person": subject}, true)]
		"printer":
			var trouble: String = ["paper", "jam"].pick_random()
			steps = [_step(trouble, {"object": "printer"}, false, trouble), _step("printout", back, true)]
		"sign":
			steps = [_step("sign", {"person": other}, true),
				_step("stamp", {"object": "stamp_desk"}, true, "stamp"), _step("sign_back", back, true)]
		"meeting":
			steps = [_step("invite", {"person": other}, false),
				_step("meeting", {"object": "meeting_table"}, false, "meeting")]
		"contract":
			steps = [_step("contract", {"object": "meeting_table"}, true, "contract"),
				_step("contract_back", back, true)]
		"decision":
			steps = [_step("decision", {"object": "my_desk"}, false, "decision")]
	# the higher the floor, the tighter the deadline
	var seconds := roundf(float(rules["time"]) * float(Balance.LEVEL_TIME_MULT[level])
		* Difficulty.value("task_time"))
	_uid += 1
	# the event of the day multiplies the usual reward (and so also that of a rush one)
	return {"uid": _uid, "type": type, "giver": giver, "subject": subject, "steps": steps, "step": 0,
		"time": seconds, "time_left": seconds, "carry": false, "scores": [],
		"pay": roundi(rules["pay"] * Balance.LEVEL_PAY_MULT[level] * Difficulty.value("pay") * DayEvents.pay_mult()),
		"rep": roundi(rules["rep"] * Balance.LEVEL_REP_MULT[level] * DayEvents.rep_mult())}


## Coffee is often wanted by the bosses of the floor.
func _coffee_drinker(giver: String, other: String) -> String:
	var bosses := people.filter(func(info): return info["key"] and info["id"] != giver)
	if not bosses.is_empty() and randf() < Balance.COFFEE_KEY_CHANCE:
		return bosses.pick_random()["id"]
	return other


## Sets what the hero holds for the current step of a task in work.
func hold(task: Dictionary) -> void:
	if not active.has(task) or task.get("with_assistant", false):
		task["carry"] = false
		return
	# once the original is in the machine the hands are empty until the copies are taken
	task["carry"] = bool(step_of(task).get("carry", false)) and copier_phase(task) in ["", "place"]


func offer_from(id: String) -> Dictionary:
	for offer in offers:
		if offer["giver"] == id:
			return offer
	return {}


## Assignments the hero does himself: the assistant's do not count against his limit.
func hero_count() -> int:
	return active.filter(func(task): return not task.get("with_assistant", false)).size()


## What the assistant could take over: the hero's own work and the offers still waiting.
func delegatable() -> Array:
	return (active + offers).filter(func(task): return not task.get("with_assistant", false) \
		and task["type"] in Balance.ASSISTANT_TYPES)


## An assignment goes to the assistant; an offer is taken in work with it.
func delegate(task: Dictionary) -> void:
	if offers.has(task):
		offers.erase(task)
		active.append(task)
	task.erase("copier")   # he starts at the copier afresh


func take(offer: Dictionary) -> bool:
	if hero_count() >= Balance.MAX_ACTIVE:
		notify.emit(Texts.t("tasks.too_many"), false)
		return false
	offers.erase(offer)
	active.append(offer)
	hold(offer)
	return true


## A workaholic dumps an urgent task on the hero.
func trap(giver: String) -> bool:
	if hero_count() >= Balance.MAX_ACTIVE:
		return false
	var task := make_task("deliver", giver)
	task["time"] *= Balance.TRAP_TIME_MULT
	task["time_left"] = task["time"]
	active.append(task)
	hold(task)
	appeared += 1
	notify.emit(Texts.t("tasks.trap"), false)
	return true


func step_of(task: Dictionary) -> Dictionary:
	return task["steps"][task["step"]]


## First active task whose current step is this person.
func task_for_person(id: String) -> Dictionary:
	for task in active:
		if not task.get("with_assistant", false) and step_of(task).get("person", "") == id:
			return task
	return {}


## The task to continue at a thing; one that only waits for the copier comes last.
func task_for_object(object: String) -> Dictionary:
	var waiting: Dictionary = {}
	for task in active:
		if task.get("with_assistant", false) or step_of(task).get("object", "") != object:
			continue
		if copier_phase(task) != "wait":
			return task
		waiting = task
	return waiting


## Is there something to do at this thing right now?
func object_wanted(object: String) -> bool:
	var task := task_for_object(object)
	return not task.is_empty() and copier_phase(task) != "wait"


## Is a call waiting for an answer?
func ringing() -> bool:
	return active.any(func(task): return not task.get("with_assistant", false) \
		and step_of(task).get("game", "") == "phone")


func title(task: Dictionary) -> String:
	var step := step_of(task)
	var key: String = step["text"]
	var phase := copier_phase(task)
	if phase == "wait" or phase == "take":
		key = "copier_" + phase
	var id: String = step.get("person", task["subject"])
	return Texts.t("work.step." + key, {"target": person(id).get("name", "")})


func offer_text(task: Dictionary) -> String:
	var args := {"target": person(task["subject"]).get("name", ""), "time": int(task["time"]), "pay": task["pay"]}
	# work with a mini-game pays by its quality
	var graded: bool = task["steps"].any(func(step): return not step.get("game", "") in ["", "decision"])
	var rush := Texts.t("work.rush_offer", {"n": Balance.RUSH_REWARD_MULT}) + "\n" if task.get("rush", false) else ""
	return rush + Texts.t("work.offer." + str(task["type"]), args) + "\n" \
		+ Texts.t("work.terms_graded" if graded else "tasks.offer_terms", args)


## How well the mini-games of a task were played: the grade {"name", "mult"}, or empty for
## a task without any.
func grade(task: Dictionary) -> Dictionary:
	var scores: Array = task.get("scores", [])
	if scores.is_empty():
		return {}
	var sum := 0.0
	for score in scores:
		sum += float(score)
	return grade_of(sum / scores.size())


func grade_of(quality: float) -> Dictionary:
	for entry in Balance.QUALITY_GRADES:
		if quality >= float(entry[0]) - 0.001:
			return {"name": entry[1], "mult": float(entry[2])}
	return {}


## The current step is done; quality 0..1 is given by a mini-game.
func advance(task: Dictionary, quality: float = -1.0) -> void:
	if not active.has(task):
		return
	var shown := ""
	if quality >= 0.0:
		task["scores"].append(clampf(quality, 0.0, 1.0))
		shown = grade_of(quality)["name"]
	if task["step"] + 1 >= task["steps"].size():
		_complete(task)
		return
	task["step"] += 1
	hold(task)
	if task.get("with_assistant", false):
		return   # the assistant's own steps pass without a word
	Sound.play("paper")
	if shown.is_empty():
		notify.emit(Texts.t("tasks.step", {"title": title(task)}), true)
	else:
		notify.emit(Texts.t("work.step_graded", {"grade": Texts.t("work.grade." + shown), "title": title(task)}),
			shown != "poor")


## Pays for a task; "pay" and "rep" of the task become what was really earned.
func _complete(task: Dictionary) -> void:
	active.erase(task)
	last_done = task
	done += 1
	task["carry"] = false
	GameState.count("tasks")
	GameState.count("ontime")
	if task.get("rush", false):
		rushes[1] += 1
	var result := grade(task)
	if not result.is_empty():
		task["pay"] = roundi(task["pay"] * result["mult"])
		task["rep"] = maxi(1, roundi(task["rep"] * result["mult"]))
	var helped: bool = task.get("with_assistant", false)
	if helped:   # the boss gives the hero less credit for what somebody else did
		task["rep"] = maxi(1, roundi(task["rep"] * Balance.ASSISTANT_REP))
	var rep := GameState.add_rep(task["rep"])
	Sound.play("done")
	var args := {"rep": rep, "pay": task["pay"]}
	var key := "tasks.done" if level == 0 else "tasks.done_pay"
	if not result.is_empty():
		args["grade"] = Texts.t("work.grade." + str(result["name"]))
		key = "work.done" if level == 0 else "work.done_pay"
	if level == 0:
		ledger += task["pay"]
	else:
		earned += task["pay"]
		GameState.add_money(task["pay"])
	if helped:
		key = "assistant.done" if level == 0 else "assistant.done_pay"
	notify.emit(Texts.t(key, args), result.get("name", "") != "poor")


func _fail(task: Dictionary) -> void:
	var text := Texts.t("assistant.failed" if task.get("with_assistant", false) else "tasks.late",
		{"title": title(task)})
	active.erase(task)
	task["carry"] = false
	late += 1
	if task.get("rush", false):
		rushes[2] += 1
	GameState.count("late")
	GameState.add_rep(roundi(Balance.LATE_REP * DayEvents.late_mult()))
	Sound.play("fail")
	notify.emit(text, false)


## A thief claims the credit for the last finished task: it no longer counts for the quota
## and its pay is taken back. Returns the task, or empty if there is nothing to claim.
func take_credit() -> Dictionary:
	if last_done.is_empty() or done <= 0:
		return {}
	var task := last_done
	last_done = {}
	done -= 1
	if level == 0:
		ledger = maxi(0, ledger - int(task["pay"]))
	else:
		earned = maxi(0, earned - int(task["pay"]))
		GameState.add_money(-int(task["pay"]))
	return task


## A thief walks off with the papers of a task in work. Returns it, or empty.
func steal_task() -> Dictionary:
	var open := active.filter(func(task): return not task.get("with_assistant", false))
	if open.is_empty():
		return {}
	var task: Dictionary = open.pick_random()
	active.erase(task)
	task["carry"] = false
	return task


## End of the day: unfinished tasks are lost, the intern is paid only for a full quota.
func finish_day() -> Dictionary:
	for task in active.duplicate():
		late += 1
		GameState.count("failed")
		GameState.add_rep(Balance.UNFINISHED_REP)
		task["carry"] = false
	active.clear()
	offers.clear()
	var paid := earned
	var quota_met := done >= Difficulty.quota(level)
	if level == 0:
		if quota_met:
			paid = ledger
			GameState.add_money(ledger)
		ledger = 0
	return {"done": done, "late": late, "pay": paid, "quota_met": quota_met}
