extends RefCounted
## Work thieves among the staff. They look like everybody else but hang about other people's
## desks. Once a day each of them goes for the hero's work: the papers of a task from his
## desk, or the credit for a finished one. While the bar fills over the thief the hero can
## walk up and press the action button; too late costs him money and reputation.
## office.gd calls the functions below and does not move the employees controlled here.

const Difficulty := preload("res://scripts/difficulty.gd")
const Staff := preload("res://scripts/staff.gd")
const DayEvents := preload("res://scripts/day_events.gd")

const LOITER := "loiter"      # strolling between other people's desks
const APPROACH := "approach"  # on the way to the loot
const STEAL := "steal"        # the bar is filling: only now can he be caught
const FLEE := "flee"          # walking away after the attempt
const PAPERS := "papers"
const CREDIT := "credit"

var office: Node
var crew: Array = []   # one dictionary per thief on the floor today


## The thieves of a floor: the same ordinary employees during the whole run (also the ones
## already gone, so that nobody takes over from a thief who disappeared). Walking people
## are chosen first.
static func ids(level: int) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = hash("%d:%d" % [int(GameState.run.get("seed", 0)), level])
	var walking: Array = []
	var seated: Array = []
	for person in Staff.list(level):
		if not person["key"]:
			(walking if person["spot"] == "walk" else seated).append(person["id"])
	var result: Array = []
	for pool in [walking, seated]:
		while not pool.is_empty() and result.size() < count(level):
			result.append(pool.pop_at(random.randi_range(0, pool.size() - 1)))
	return result


## How many thieves work on a floor: harder difficulties add to the floors that have any.
static func count(level: int) -> int:
	var base := int(Balance.THIEF_COUNT[level])
	return 0 if base == 0 else base + int(Difficulty.value("extra_thieves"))


## Is this person a thief? Only ordinary employees ("f<floor>_<n>") can be.
static func is_thief(id: String) -> bool:
	var parts := id.trim_prefix("f").split("_")
	if not id.begins_with("f") or parts.size() != 2 or not parts[0].is_valid_int():
		return false
	var level := int(parts[0])
	return level >= 0 and level < Balance.THIEF_COUNT.size() and ids(level).has(id)


func setup(owner_office: Node) -> void:
	office = owner_office
	crew = []
	var level: int = office.level
	var mine := ids(level)
	var due: float = Balance.THIEF_FIRST_TRY[level] + randf() * Balance.THIEF_RANDOM_DELAY
	var waiting: Array = office.people.filter(func(employee): return mine.has(employee.info["id"]))
	waiting.shuffle()
	for employee in waiting:
		if not employee.walker:  # he does not sit still: his seat stays empty today
			office.map.unblock(employee.info["cell"])
			employee.walker = true
		# on a quiet day they only stroll about
		crew.append({"who": employee, "phase": LOITER, "due": due, "done": not DayEvents.thieves_out(), "kind": "",
			"goal": Vector2.ZERO, "face": Vector2.ZERO, "time": 0.0, "wait": randf() * 2.0})
		due += Balance.THIEF_PAUSE[level] + randf() * Balance.THIEF_RANDOM_DELAY


## Called while the working day runs.
func update(delta: float) -> void:
	for thief in crew:
		var employee: RefCounted = thief["who"]
		employee.activity_time -= delta
		if employee.activity_time <= 0.0:
			employee.activity = ""
		match thief["phase"]:
			LOITER:
				if not thief["done"] and office.elapsed >= thief["due"] and not _somebody_busy():
					_set_out(thief)
				else:
					_stroll(thief, delta)
			APPROACH:
				_approach(thief, delta)
			STEAL:
				_rummage(thief, delta)
			FLEE:
				employee.activity = ""
				if employee.path.is_empty():
					thief["phase"] = LOITER
				else:
					_move(employee, delta, Balance.THIEF_SPEED[office.level])


## Is this employee moved by the thief logic instead of by the usual office routine?
func controls(employee: RefCounted) -> bool:
	return crew.any(func(thief): return thief["who"] == employee)


## What the action button would do near a thief: {"kind": "thief", "person", "label", "score"}
## or empty. The lower score wins (office.nearest()).
func nearest(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for thief in crew:
		if thief["phase"] != STEAL:
			continue
		var employee: RefCounted = thief["who"]
		var distance: float = at.distance_to(employee.pos)
		# a theft in progress wins over every person and object within reach
		if distance <= Balance.INTERACT_RADIUS and (best.is_empty() or distance - 2000.0 < best["score"]):
			best = {"kind": "thief", "person": employee, "score": distance - 2000.0,
				"label": Texts.t("thief.prompt", {"name": employee.info["name"]})}
	return best


## The hero catches the thief in the act.
func stop(target: Dictionary) -> void:
	for thief in crew:
		var employee: RefCounted = thief["who"]
		if thief["phase"] != STEAL or employee != target.get("person"):
			continue
		_expose(employee.info["id"])
		GameState.change_relation(employee.info["id"], Balance.THIEF_CAUGHT_RELATION)
		Sound.play("done")
		office.hud.toast(Texts.t("thief.caught", {"name": employee.info["name"]}))
		_leave(thief)


## Thefts in progress, drawn above the thief: {"pos" in floor pixels, "progress" 0..1}.
func alerts() -> Array:
	var result: Array = []
	for thief in crew:
		if thief["phase"] == STEAL:
			result.append({"pos": thief["who"].pos,
				"progress": thief["time"] / float(Balance.THIEF_STEAL_TIME[office.level])})
	return result


## Where every thief who is going for the hero's work stands, on the way and while he
## steals (floor pixels): markers.gd hangs a blinking red "!" over him.
func threats() -> Array:
	return crew.filter(func(thief): return thief["phase"] == APPROACH or thief["phase"] == STEAL) \
		.map(func(thief): return thief["who"].pos)


# ---------------------------------------------------------------- the attempt

## Only one theft at a time: two bars at once could not both be stopped.
func _somebody_busy() -> bool:
	return crew.any(func(thief): return thief["phase"] == APPROACH or thief["phase"] == STEAL)


## Tasks whose papers lie on the desk: not with the assistant, not in the hero's hands and
## not the one he is working at this moment.
func _on_desk() -> Array:
	var at_work: Dictionary = office.minigame_task if office.working() else {}
	return office.tasks.active.filter(func(task): return not task.get("with_assistant", false) \
		and not task.get("carry", false) and not is_same(task, at_work))


func _available(kind: String) -> bool:
	if kind == PAPERS:
		return not _on_desk().is_empty()
	return not office.tasks.last_done.is_empty() and office.tasks.done > 0


## Chooses the loot and the way to it; tries again later if there is nothing to take.
func _set_out(thief: Dictionary) -> void:
	var kinds: Array = [PAPERS, CREDIT].filter(_available)
	if not kinds.is_empty():
		var kind: String = kinds.pick_random()
		if _walk_to_loot(thief, kind):
			thief["kind"] = kind
			thief["phase"] = APPROACH
			thief["time"] = 0.0
			thief["who"].activity = ""
			return
	_postpone(thief)


## Papers are taken at the hero's desk; credit is claimed beside the first key person of
## the floor (the one in charge), or at the desk if that one is gone.
func _walk_to_loot(thief: Dictionary, kind: String) -> bool:
	var map: RefCounted = office.map
	var targets: Array = []
	if kind == CREDIT:
		for employee in office.people:
			if employee.info["key"] and employee.info["spot"] == "a":
				targets = [map.cell_of(employee.pos)]
	if targets.is_empty():
		targets = map.cells_of("my_desk")
	var employee: RefCounted = thief["who"]
	var best := PackedVector2Array()
	var face := Vector2.ZERO
	for cell in targets:
		var path: PackedVector2Array = map.path_to(map.cell_of(employee.pos), cell)
		if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
			best = path
			face = map.center(cell)
	if best.is_empty():
		return false
	employee.path = best
	thief["goal"] = best[best.size() - 1]
	thief["face"] = face
	return true


func _approach(thief: Dictionary, delta: float) -> void:
	var employee: RefCounted = thief["who"]
	employee.activity = ""
	if employee.pos.distance_to(thief["goal"]) > 1.0:
		if employee.path.is_empty():  # somebody stopped him for a word: on he goes
			employee.path = office.map.path_to(office.map.cell_of(employee.pos),
				office.map.cell_of(thief["goal"]))
		_move(employee, delta, Balance.THIEF_SPEED[office.level])
		return
	employee.anim = 0.0
	_turn(employee, thief["face"])
	if not _available(thief["kind"]):
		_postpone(thief)  # the loot is gone: something else, a little later
		return
	# a crafty thief waits until the hero looks the other way, but not for ever
	thief["time"] += delta
	if office.player.pos.distance_to(employee.pos) < Balance.THIEF_SAFE_DISTANCE[office.level] \
			and thief["time"] < Balance.THIEF_PATIENCE:
		return
	thief["phase"] = STEAL
	thief["time"] = 0.0
	Sound.play("thief")
	office.hud.toast(Texts.t("thief.alarm_" + thief["kind"]), false)


func _rummage(thief: Dictionary, delta: float) -> void:
	var employee: RefCounted = thief["who"]
	employee.activity = ""
	employee.anim += delta
	_turn(employee, thief["face"])
	if not _available(thief["kind"]):
		_postpone(thief)
		return
	thief["time"] += delta
	if thief["time"] >= float(Balance.THIEF_STEAL_TIME[office.level]):
		_succeed(thief)


func _succeed(thief: Dictionary) -> void:
	var tasks: RefCounted = office.tasks
	var level: int = office.level
	var employee: RefCounted = thief["who"]
	var before := _wallet()
	var text := ""
	if thief["kind"] == PAPERS:
		var all: Array = tasks.active.duplicate()
		var allowed := _on_desk()
		# the task manager picks among the tasks it is shown: only those on the desk
		for task in all:
			if not allowed.has(task):
				tasks.active.erase(task)
		var stolen: Dictionary = tasks.steal_task()
		var title: String = "" if stolen.is_empty() else tasks.title(stolen)
		tasks.active.assign(all.filter(func(task): return not is_same(task, stolen)))
		if stolen.is_empty():
			_postpone(thief)
			return
		var fine := roundi(stolen["pay"] * Balance.THIEF_PAPERS_MONEY)
		if level == 0:  # the intern has no money yet, only the day's list
			tasks.ledger = maxi(0, tasks.ledger - fine)
		else:
			tasks.earned = maxi(0, tasks.earned - fine)
			GameState.add_money(-fine)
		var rep := GameState.add_rep(-int(Balance.THIEF_REP_LOSS[level]))
		text = Texts.t("thief.stole_papers", {"name": employee.info["name"], "title": title, "rep": rep,
			"money": before - _wallet()})
	else:
		if tasks.take_credit().is_empty():
			_postpone(thief)
			return
		var rep := GameState.add_rep(-int(Balance.THIEF_REP_LOSS[level]))
		text = Texts.t("thief.stole_credit", {"name": employee.info["name"], "rep": rep,
			"money": before - _wallet()})
	_expose(employee.info["id"])
	Sound.play("fail")
	office.hud.toast(text, false)
	_leave(thief)


## The money a theft can reach: the wallet, for the intern the day's list.
func _wallet() -> int:
	return office.tasks.ledger if office.level == 0 else int(GameState.run["money"])


## From now on the hero knows who this is.
func _expose(id: String) -> void:
	if not GameState.run["known_thieves"].has(id):
		GameState.run["known_thieves"].append(id)


func _postpone(thief: Dictionary) -> void:
	thief["phase"] = LOITER
	thief["due"] = office.elapsed + Balance.THIEF_RETRY
	thief["who"].path = PackedVector2Array()


## The attempt is over for today: he walks off.
func _leave(thief: Dictionary) -> void:
	var employee: RefCounted = thief["who"]
	var map: RefCounted = office.map
	thief["done"] = true
	thief["phase"] = FLEE
	thief["time"] = 0.0
	employee.path = map.path_to(map.cell_of(employee.pos), map.random_free_cell())


# ---------------------------------------------------------------- movement

## Wanders from one colleague's desk to another and lingers there.
func _stroll(thief: Dictionary, delta: float) -> void:
	var employee: RefCounted = thief["who"]
	var map: RefCounted = office.map
	# like every walker he stops next to the hero and while he drinks or talks
	if employee.activity != "" or employee.pos.distance_to(office.player.pos) < 30.0:
		employee.anim = 0.0
		return
	if not employee.path.is_empty():
		_move(employee, delta, Balance.WALKER_SPEED)
		return
	employee.anim = 0.0
	thief["wait"] -= delta
	if thief["wait"] > 0.0:
		return
	thief["wait"] = 1.5 + randf() * 2.0
	var desks: Array = map.cells_of("desk")
	var goal: Vector2i = map.random_free_cell() if desks.is_empty() else desks.pick_random()
	employee.path = map.path_to(map.cell_of(employee.pos), goal)


func _move(employee: RefCounted, delta: float, speed: float) -> void:
	employee.anim += delta
	employee.step_along(delta, speed)


func _turn(employee: RefCounted, point: Vector2) -> void:
	var way: Vector2 = point - employee.pos
	if absf(way.x) > absf(way.y):
		employee.dir = Art.DIR_LEFT if way.x < 0 else Art.DIR_RIGHT
	else:
		employee.dir = Art.DIR_UP if way.y < 0 else Art.DIR_DOWN
