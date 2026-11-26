extends "res://scripts/employee.gd"
## The hero's assistant (from the manager level): runs around nearby and carries papers.
## No loyalty scale: he just helps.

const NEAR := 100.0   # starts to catch up when farther than this from the hero

var task: Dictionary = {}   # the delivery in progress
var target_id := ""


func create(cell: Vector2i, map: FloorMap) -> void:
	info = {"id": "assistant", "name": Texts.t("assistant_name"), "role": Texts.t("roles.assistant"),
		"type": "assistant", "key": true}
	look = Art.assistant_look()
	pos = map.center(cell)
	walker = true


func is_busy() -> bool:
	return not task.is_empty()


## Takes the papers of a task to the employee at the given position.
func carry(new_task: Dictionary, person_id: String, goal: Vector2, map: FloorMap) -> void:
	task = new_task
	task["with_assistant"] = true
	task["carry"] = false   # the papers are in his hands now
	target_id = person_id
	path = map.path_to(map.cell_of(pos), map.cell_of(goal))


## Returns the finished task once it has been delivered, otherwise an empty dictionary.
func work(delta: float, map: FloorMap, hero: Vector2, goal: Vector2) -> Dictionary:
	anim += delta
	if is_busy():
		if path.is_empty() or pos.distance_to(goal) < 36.0:
			var finished := task
			task = {}
			target_id = ""
			path = PackedVector2Array()
			return finished
		step_along(delta, Balance.ASSISTANT_SPEED)
		return {}
	var distance := pos.distance_to(hero)
	if distance < 44.0:
		path = PackedVector2Array()
		anim = 0.0
		return {}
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
	return {}
