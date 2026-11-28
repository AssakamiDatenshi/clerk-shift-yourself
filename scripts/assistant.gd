extends "res://scripts/employee.gd"
## The hero's assistant (from the manager level): takes assignments over and does them
## himself, one after another - at most Balance.ASSISTANT_SLOTS at a time. He walks to the
## same places the hero would, needs Balance.ASSISTANT_WORK seconds for every piece of work
## and cannot stop a deadline. No loyalty scale: he just helps.

const NEAR := 100.0   # with nothing to do he catches up when farther than this from the hero
const REACH := 36.0   # how near a person or a thing he has to be
const DETOUR := 1.25  # walls and desks make a way longer than the straight line (estimates)

var level := 2
var queue: Array = []    # the assignments he holds; he is busy with the first
var working := false     # he stands at the place of the current part and does it
var left := 0.0          # seconds of that part left
var total := 1.0         # and how long it takes altogether
var _current: Dictionary = {}
var _goal := Vector2.INF


func create(cell: Vector2i, map: FloorMap, at_level: int) -> void:
	info = {"id": "assistant", "name": Texts.t("assistant_name"), "role": Texts.t("roles.assistant"),
		"type": "assistant", "key": true}
	look = Art.assistant_look()
	pos = map.center(cell)
	walker = true
	level = at_level


func capacity() -> int:
	return int(Balance.ASSISTANT_SLOTS[level])


func is_busy() -> bool:
	return not queue.is_empty()


func is_full() -> bool:
	return queue.size() >= capacity()


## Takes an assignment over. from: "hero" for papers the hero holds, otherwise the id of the
## colleague who is waiting to give it; either way he goes there first.
func accept(task: Dictionary, from: String) -> void:
	task["with_assistant"] = true
	task["carry"] = false
	task["pickup"] = from
	queue.append(task)


## The hero takes an assignment back.
func give_back(task: Dictionary) -> void:
	queue.erase(task)
	task.erase("pickup")
	task["with_assistant"] = false


## "office" below is the office screen (or the balance simulator's stand-in for it): it has
## map, tasks, player.pos, person_position() and object_point().

## Called while the working day runs.
func work(delta: float, office: Object) -> void:
	anim += delta
	# what ran out of time (or was taken from him) is gone
	queue = queue.filter(func(task): return office.tasks.active.has(task))
	if queue.is_empty():
		_current = {}
		working = false
		_follow(delta, office.map, office.player.pos)
		return
	var task: Dictionary = queue[0]
	if not is_same(task, _current):
		_current = task
		working = false
		_goal = Vector2.INF
	if working:
		anim = 0.0
		left -= delta
		if left <= 0.0:
			working = false
			_goal = Vector2.INF
			_finish_part(task, office)
		return
	var goal := goal_of(task, task["step"], task.has("pickup"), office)
	if pos.distance_to(goal) < REACH or path.is_empty() and _goal.distance_to(goal) < 1.0:
		path = PackedVector2Array()
		working = true
		total = part_seconds(task, task["step"], task.has("pickup"))
		left = total
		face(goal)
		return
	if _goal.distance_to(goal) > 48.0 or path.is_empty():
		_goal = goal
		path = route(office.map, goal)
	step_along(delta, Balance.ASSISTANT_SPEED)


## Where a part of an assignment is done: the pick-up, or one of its steps.
func goal_of(task: Dictionary, step_index: int, pickup: bool, office: Object) -> Vector2:
	if pickup:
		var from := str(task.get("pickup", task["giver"]))
		return office.player.pos if from == "hero" else office.person_position(from)
	var step: Dictionary = task["steps"][step_index]
	if step.has("person"):
		return office.person_position(step["person"])
	return office.object_point(step["object"], pos)


func part_seconds(task: Dictionary, step_index: int, pickup: bool) -> float:
	var game := "" if pickup else str(task["steps"][step_index].get("game", ""))
	if game == "":
		return Balance.ASSISTANT_HANDOVER
	var seconds := float(Balance.ASSISTANT_WORK[level])
	if game == "copier":
		seconds += float(Balance.COPIER_SECONDS[level])
	return seconds


## Roughly how long he would need for an assignment, starting at a point. Returns
## [seconds, where he ends up]. from: see accept(); "" for one he already holds.
func estimate(task: Dictionary, start: Vector2, from: String, office: Object) -> Array:
	var seconds := 0.0
	var at := start
	var parts: Array = []
	if from != "" or task.has("pickup"):
		parts.append([task["step"], true])
	for i in range(task["step"], task["steps"].size()):
		parts.append([i, false])
	for part in parts:
		var goal: Vector2
		if part[1] and from != "":
			goal = office.player.pos if from == "hero" else office.person_position(from)
		else:
			goal = goal_of(task, part[0], part[1], office)
		if working and is_same(task, _current) and part == parts[0]:
			seconds += left
		else:
			seconds += maxf(0.0, at.distance_to(goal) - REACH) * DETOUR / Balance.ASSISTANT_SPEED
			seconds += part_seconds(task, part[0], part[1])
		at = goal
	return [seconds, at]


## How long until he is free: [seconds, where he will stand].
func backlog(office: Object, until: Dictionary = {}) -> Array:
	var seconds := 0.0
	var at := pos
	for task in queue:
		if is_same(task, until):
			break
		var part := estimate(task, at, "", office)
		seconds += part[0]
		at = part[1]
	return [seconds, at]


func _finish_part(task: Dictionary, office: Object) -> void:
	if task.has("pickup"):
		task.erase("pickup")
		Sound.play("paper")
		return
	var game := str(task["steps"][task["step"]].get("game", ""))
	office.tasks.advance(task, Balance.ASSISTANT_QUALITY if game != "" else -1.0)
	if not office.tasks.active.has(task):
		queue.erase(task)


func _follow(delta: float, map: FloorMap, hero: Vector2) -> void:
	var distance := pos.distance_to(hero)
	if distance < 44.0:
		path = PackedVector2Array()
		anim = 0.0
		return
	wait -= delta
	if path.is_empty() and (wait <= 0.0 or distance > NEAR):
		var around := map.cell_of(hero) + Vector2i(randi_range(-2, 2), randi_range(-2, 2))
		if not map.is_solid(around):
			path = map.path_to(map.cell_of(pos), around)
			wait = 0.5 + randf() * 1.5
	if path.is_empty():
		anim = 0.0
	else:
		step_along(delta, Balance.ASSISTANT_SPEED)
