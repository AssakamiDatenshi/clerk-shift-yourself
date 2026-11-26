extends RefCounted
## Assignments of one working day: offers, steps, deadlines, rewards.
## A step is {"person": id} (walk up to someone) or {"object": name, "game": name}.

signal notify(text: String, good: bool)

var level := 0
var people: Array = []     # person info dictionaries present today (see staff.gd)
var offers: Array = []     # waiting to be taken, one per giver
var active: Array = []
var done := 0
var appeared := 0           # assignments that showed up today (for the balance simulator)
var late := 0
var earned := 0            # money already paid today
var ledger := 0            # intern money, paid only if the quota is met
var offer_timer := 0.0
var last_done: Dictionary = {}   # the task whose credit a thief may claim
var _uid := 0


func setup(at_level: int, present: Array) -> void:
	level = at_level
	people = present
	for _i in Balance.FIRST_OFFERS:
		add_offer()
	offer_timer = Balance.OFFER_INTERVAL[level]


func person(id: String) -> Dictionary:
	for info in people:
		if info["id"] == id:
			return info
	return {}


func update(delta: float) -> void:
	offer_timer -= delta
	if offer_timer <= 0.0:
		offer_timer = Balance.OFFER_INTERVAL[level]
		if offers.size() < Balance.MAX_OFFERS:
			add_offer()
	for task in active.duplicate():
		if task.get("with_assistant", false):
			continue  # delivered by the assistant, the deadline is already met
		task["time_left"] -= delta
		if task["time_left"] <= 0.0:
			_fail(task)


func _random_person(excluded: Array) -> String:
	var pool := people.filter(func(info): return not excluded.has(info["id"]))
	return "" if pool.is_empty() else str(pool.pick_random()["id"])


## Builds a new offer from a random person (or the given one).
func add_offer(type: String = "", giver: String = "") -> Dictionary:
	if giver.is_empty():
		var taken: Array = offers.map(func(offer): return offer["giver"])
		giver = _random_person(taken)
	if giver.is_empty():
		return {}
	if type.is_empty():
		type = (Balance.LEVEL_TASKS[level] as Array).pick_random()
	var task := make_task(type, giver)
	offers.append(task)
	appeared += 1
	return task


func make_task(type: String, giver: String) -> Dictionary:
	var rules: Dictionary = Balance.TASKS[type]
	var steps: Array = []
	var subject := ""
	match type:
		"deliver":
			steps = [{"person": _random_person([giver])}]
		"sort":
			steps = [{"object": "shelf"}, {"object": "sort_table", "game": "sort"}]
		"report":
			steps = [{"object": "my_desk", "game": "report"}]
		"sign":
			var first := _random_person([giver])
			var second := _random_person([giver, first])
			steps = [{"person": first}, {"person": second}, {"person": giver, "back": true}]
		"meeting":
			steps = [{"object": "meeting_table", "game": "meeting"}]
		"decision":
			subject = _random_person([giver])
			steps = [{"object": "my_desk", "game": "decision"}]
	# the higher the floor, the tighter the deadline
	var seconds := roundf(float(rules["time"]) * float(Balance.LEVEL_TIME_MULT[level]))
	_uid += 1
	return {"uid": _uid, "type": type, "giver": giver, "subject": subject, "steps": steps, "step": 0,
		"time": seconds, "time_left": seconds,
		"pay": roundi(rules["pay"] * Balance.LEVEL_PAY_MULT[level]), "rep": int(rules["rep"])}


func offer_from(id: String) -> Dictionary:
	for offer in offers:
		if offer["giver"] == id:
			return offer
	return {}


func take(offer: Dictionary) -> bool:
	if active.size() >= Balance.MAX_ACTIVE:
		notify.emit(Texts.t("tasks.too_many"), false)
		return false
	offers.erase(offer)
	active.append(offer)
	return true


## A workaholic dumps an urgent task on the hero.
func trap(giver: String) -> bool:
	if active.size() >= Balance.MAX_ACTIVE:
		return false
	var task := make_task("deliver", giver)
	task["time"] *= Balance.TRAP_TIME_MULT
	task["time_left"] = task["time"]
	active.append(task)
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


func task_for_object(object: String) -> Dictionary:
	for task in active:
		if step_of(task).get("object", "") == object:
			return task
	return {}


## Deliveries that the assistant can carry.
func carryable() -> Array:
	return active.filter(func(task): return not task.get("with_assistant", false) \
		and step_of(task).has("person") and task["step"] == task["steps"].size() - 1)


func title(task: Dictionary) -> String:
	var step := step_of(task)
	var who: String = person(step.get("person", "")).get("name", "")
	match task["type"]:
		"deliver":
			return Texts.t("tasks.deliver", {"target": who})
		"sort":
			return Texts.t("tasks.sort_%d" % (task["step"] + 1))
		"sign":
			return Texts.t("tasks.sign_back" if step.get("back", false) else "tasks.sign", {"target": who})
		"decision":
			return Texts.t("tasks.decision", {"target": person(task["subject"]).get("name", "")})
	return Texts.t("tasks." + task["type"])


func offer_text(task: Dictionary) -> String:
	var args := {}
	if task["type"] == "deliver":
		args["target"] = person(step_of(task)["person"]).get("name", "")
	elif task["type"] == "sign":
		args["target"] = "%s, %s" % [person(task["steps"][0]["person"]).get("name", ""),
			person(task["steps"][1]["person"]).get("name", "")]
	elif task["type"] == "decision":
		args["target"] = person(task["subject"]).get("name", "")
	return Texts.t("tasks.offer_" + task["type"], args) + "\n" \
		+ Texts.t("tasks.offer_terms", {"time": int(task["time"]), "pay": task["pay"]})


## The current step is done.
func advance(task: Dictionary) -> void:
	if not active.has(task):
		return
	task["step"] += 1
	if task["step"] < task["steps"].size():
		Sound.play("paper")
		notify.emit(Texts.t("tasks.step", {"title": title(task)}), true)
	else:
		_complete(task)


func _complete(task: Dictionary) -> void:
	active.erase(task)
	last_done = task
	done += 1
	GameState.count("tasks")
	GameState.count("ontime")
	var rep := GameState.add_rep(task["rep"])
	Sound.play("done")
	if level == 0:
		ledger += task["pay"]
		notify.emit(Texts.t("tasks.done", {"rep": rep}), true)
	else:
		earned += task["pay"]
		GameState.add_money(task["pay"])
		notify.emit(Texts.t("tasks.done_pay", {"rep": rep, "pay": task["pay"]}), true)


func _fail(task: Dictionary) -> void:
	var text := Texts.t("tasks.late", {"title": title(task)})
	active.erase(task)
	late += 1
	GameState.count("late")
	GameState.add_rep(Balance.LATE_REP)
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
	return task


## End of the day: unfinished tasks are lost, the intern is paid only for a full quota.
func finish_day() -> Dictionary:
	for task in active.duplicate():
		if task.get("with_assistant", false):
			_complete(task)
			continue
		late += 1
		GameState.count("failed")
		GameState.add_rep(Balance.UNFINISHED_REP)
	active.clear()
	offers.clear()
	var paid := earned
	var quota_met: bool = done >= int(Balance.DAY_QUOTA[level])
	if level == 0:
		if quota_met:
			paid = ledger
			GameState.add_money(ledger)
		ledger = 0
	return {"done": done, "late": late, "pay": paid, "quota_met": quota_met}
