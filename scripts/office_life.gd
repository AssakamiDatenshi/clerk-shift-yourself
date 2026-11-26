extends RefCounted
## What colleagues are seen doing: typing, drinking coffee, chatting, resting. Pure show:
## it never changes tasks, relations or any number of the game.

const TALK_DISTANCE := 120.0
const WALKER_DISTANCE := 50.0

var timer := 1.0


func update(delta: float, people: Array) -> void:
	timer -= delta
	if timer > 0.0 or people.is_empty():
		return
	timer = randf_range(0.7, 1.6)
	var idle := people.filter(func(person): return person.activity == "" and not person.walker)
	if not idle.is_empty():
		var someone: RefCounted = idle.pick_random()
		var roll := randf()
		if roll < 0.35:
			someone.act("drink", 3.0)
		elif roll < 0.65:
			var partner := _near(someone, people, TALK_DISTANCE)
			if partner:
				someone.act("talk", 3.0)
				partner.act("talk", 3.0)
		else:
			someone.act("rest", 2.0)
	# somebody passing by stops for a word
	var walkers := people.filter(func(person): return person.walker and person.activity == "")
	if not walkers.is_empty() and randf() < 0.5:
		var walker: RefCounted = walkers.pick_random()
		var partner := _near(walker, people, WALKER_DISTANCE)
		if partner:
			walker.act("talk", 2.5)
			partner.act("talk", 2.5)


func _near(person: RefCounted, people: Array, reach: float) -> RefCounted:
	for other in people:
		if other != person and other.activity == "" and other.pos.distance_to(person.pos) < reach:
			return other
	return null
