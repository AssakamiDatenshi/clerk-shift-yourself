extends RefCounted
## An office worker: sits at a desk or walks between desks.

const FloorMap := preload("res://scripts/floor_map.gd")

var info: Dictionary   # see staff.gd
var look: Dictionary
var pos := Vector2.ZERO
var dir := 0
var anim := 0.0
var walker := false
var path := PackedVector2Array()
var wait := 0.0
var activity := ""        # what is seen: "", "drink", "talk", "rest"
var activity_time := 0.0
var to_coffee := false    # walking to a coffee machine or a cooler


func setup(person: Dictionary, map: FloorMap) -> void:
	info = person
	look = Art.person_look(person)
	pos = map.center(person["cell"])
	walker = person["spot"] == "walk"
	wait = randf() * 3.0
	if not walker:
		map.block(person["cell"])


func frame() -> int:
	if walker:
		return int(anim * 5.0) % 2
	return int(anim * 1.5) % 2  # sitting people type slowly


## Starts a visible activity for a while.
func act(what: String, seconds: float) -> void:
	activity = what
	activity_time = seconds
	if walker:
		path = PackedVector2Array()


## gathering: canteen cells; during lunch walking people drift there (a clue without a watch).
## spots: coffee machines and coolers.
func update(delta: float, map: FloorMap, hero: Vector2, gathering: Array = [], spots: Array = []) -> void:
	anim += delta
	activity_time -= delta
	if activity_time <= 0.0:
		activity = ""
	if not walker:
		return
	# stop next to the hero so that talking is easy
	if pos.distance_to(hero) < 30.0:
		anim = 0.0
		return
	if activity != "":
		anim = 0.0
		return
	if path.is_empty():
		anim = 0.0
		if to_coffee:
			to_coffee = false
			act("drink", 3.0)
			return
		wait -= delta
		if wait <= 0.0:
			var goal := map.random_free_cell() if gathering.is_empty() else gathering.pick_random() as Vector2i
			if gathering.is_empty() and not spots.is_empty() and randf() < 0.35:
				goal = spots.pick_random()
				to_coffee = true
			path = map.path_to(map.cell_of(pos), goal)
			wait = 1.0 + randf() * 3.0
		return
	step_along(delta, Balance.WALKER_SPEED)


## Moves along the current path; used by walkers and by the assistant.
func step_along(delta: float, speed: float) -> void:
	var left := speed * delta
	while left > 0.0 and not path.is_empty():
		var target := path[0]
		var offset := target - pos
		if offset.length() <= left:
			pos = target
			left -= offset.length()
			path.remove_at(0)
		else:
			pos += offset.normalized() * left
			left = 0.0
		if offset.length() > 0.5:
			if absf(offset.x) > absf(offset.y):
				dir = Art.DIR_LEFT if offset.x < 0 else Art.DIR_RIGHT
			else:
				dir = Art.DIR_UP if offset.y < 0 else Art.DIR_DOWN
