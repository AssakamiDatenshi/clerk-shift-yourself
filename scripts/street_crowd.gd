extends RefCounted
## The rush hour: a fixed pool of passers-by. They walk both ways along the two pavements,
## stroll or hurry, stop to look at windows, chat, drink coffee, go into doors and come out
## of them, and cross the road only on a zebra, while the cars stand before it. Whoever
## leaves the neighbourhood of the camera is used again, out of sight.

const Map := preload("res://scripts/street_map.gd")
const ActorView := preload("res://scripts/actor_view.gd")

enum {WALK, PAUSE, TO_KERB, WAIT, CROSS, ENTER, LEAVE}

const LOOKS := 20              # different people painted; the others are their twins
const BEFORE := 110.0          # people live this far left of the camera
const AFTER := 430.0           # and this far right of its left edge
const HURRY := 48.0            # from this speed on a person is in a hurry
const FADE := 1.6              # how fast a person appears in a doorway
const ALLEY_LANE := 104.0      # in front of the alley people keep to the kerb
const TYPES := ["workaholic", "sycophant", "gossip", "key", "passer"]
const SHIRTS := ["c43c55", "2f8f9d", "e0a030", "6a54c0", "3f9e5a", "e8e4f0", "2b2d42", "d96fa8", "8a5a36", "4a74d9"]
const PANTS := ["23243a", "4a3b52", "2e4a5e", "5a4a34", "7a2f4a", "33503c"]
const EXTRAS := ["", "", "", "hat", "cap", "bag", "backpack", ""]

var people: Array = []         # the pool, see _new_person
var limit := 30
var near_limit := 5
var camera := 0.0
var traffic: RefCounted        # street_traffic.gd: the lights and the cars
var rng := RandomNumberGenerator.new()
var crossings_made := 0
var avoid := Vector2(-1000, -1000)   # the hero's feet: walkers pass behind him
var _looks: Array = []
var _doors: Array = Map.doors()
var _extras: Dictionary = {}


func setup(parent: Node, pool: int, traffic_of: RefCounted, seed_value: int = 0) -> void:
	traffic = traffic_of
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	for i in LOOKS:
		_looks.append(_look(i))
	for kind in ["hat", "cap", "bag", "backpack"]:
		var picture: RefCounted = Art.sprite("street/extra_" + kind)
		_extras[kind] = picture.frame_texture() if picture else _paint_extra(kind)
	for i in pool:
		people.append(_new_person(parent, i % LOOKS))
	limit = pool


## A passer-by: the shapes of the staff painter with street colours. The same every evening.
## PNG: characters/passerby_<n>/<animation>.png or characters/passerby.png.
func _look(index: int) -> Dictionary:
	var type: String = TYPES[index % TYPES.size()]
	var look: Dictionary = Art.person_look({"id": "passerby_%d" % index, "type": type,
		"female": index % 5 in [1, 2] or index % 7 == 3}).duplicate()
	look["shirt"] = Color(str(SHIRTS[(index * 3) % SHIRTS.size()]))
	look["pants"] = Color(str(PANTS[(index * 5) % PANTS.size()]))
	if index % 6 == 5:
		look["hair"] = Color("cfd0da")
	if index % 4 == 0:
		look["car"] = 2    # carries a briefcase
	look["sprites"] = ["passerby_%d" % index, "passerby"]
	return look


## PNG: street/extra_<kind>.png, otherwise painted here.
func _paint_extra(kind: String) -> ImageTexture:
	var image := Image.create_empty(16, 10, false, Image.FORMAT_RGBA8)
	var ink := Color("17121f")
	match kind:
		"hat":
			image.fill_rect(Rect2i(1, 5, 14, 3), ink)
			image.fill_rect(Rect2i(4, 1, 8, 6), ink)
			image.fill_rect(Rect2i(5, 2, 6, 4), Color("6a5040"))
			image.fill_rect(Rect2i(2, 6, 12, 1), Color("8a6a50"))
			image.fill_rect(Rect2i(5, 4, 6, 1), Color("e0b040"))
		"cap":
			image.fill_rect(Rect2i(3, 3, 10, 5), ink)
			image.fill_rect(Rect2i(4, 4, 8, 3), Color("e8455a"))
			image.fill_rect(Rect2i(0, 6, 6, 2), Color("a82a3c"))
		"bag":
			image.fill_rect(Rect2i(4, 2, 8, 8), ink)
			image.fill_rect(Rect2i(5, 3, 6, 6), Color("e8d8b0"))
			image.fill_rect(Rect2i(6, 0, 4, 1), ink)
			image.fill_rect(Rect2i(6, 5, 4, 2), Color("e0407a"))
		_:
			image.fill_rect(Rect2i(4, 0, 7, 10), ink)
			image.fill_rect(Rect2i(5, 1, 5, 8), Color("2f9e8a"))
			image.fill_rect(Rect2i(5, 5, 5, 1), Color("17504a"))
	return ImageTexture.create_from_image(image)


func _new_person(parent: Node, look: int) -> Dictionary:
	var node := Node2D.new()
	var shadow := Sprite2D.new()
	shadow.texture = Art.shadow_texture()
	shadow.position = Vector2(0, -1)
	node.add_child(shadow)
	var sprite := AnimatedSprite2D.new()
	sprite.centered = false
	sprite.offset = -ActorView.FEET
	sprite.sprite_frames = Art.frames(_looks[look])
	node.add_child(sprite)
	var extra := Sprite2D.new()
	node.add_child(extra)
	node.visible = false
	parent.add_child(node)
	return {"node": node, "sprite": sprite, "shadow": shadow, "extra": extra, "active": false,
		"state": WALK, "x": 0.0, "y": 0.0, "side": 0, "dir": 1, "speed": 28.0, "lane": 100.0,
		"timer": 0.0, "think": 0.0, "cross": -1, "skip": -1, "target": 0.0, "alpha": 1.0, "anim": "",
		"kind": "", "door": 0.0}


func active_count() -> int:
	return people.filter(func(p): return p["active"]).size()


func fill(at_camera: float) -> void:
	camera = at_camera
	for person in people:
		_remove(person)
	for i in mini(limit, people.size()):
		_spawn(people[i], true)


func step(delta: float, at_camera: float) -> void:
	camera = at_camera
	var walking := 0
	for person in people:
		if not person["active"]:
			continue
		var gone: bool = person["x"] < camera - BEFORE or person["x"] > camera + AFTER
		if gone or (walking >= limit and not _seen(person["x"]) and person["state"] != CROSS):
			_remove(person)
			continue
		walking += 1
		_act(person, delta)
	for person in people:
		if walking >= limit:
			break
		if not person["active"]:
			_spawn(person, false)
			walking += 1


func _seen(x: float) -> bool:
	return x > camera - 18.0 and x < camera + Map.SEEN.x + 18.0


func _remove(person: Dictionary) -> void:
	if person["active"] and person["state"] == CROSS:
		traffic.people[person["cross"]] -= 1
	person["active"] = false
	person["node"].visible = false


func _spawn(person: Dictionary, anywhere: bool) -> void:
	var near := people.filter(func(p): return p["active"] and p["side"] == 1).size()
	var side := 1 if near < near_limit else 0
	var walk := Map.FAR_WALK if side == 0 else Map.NEAR_WALK
	var dir := 1 if rng.randf() < 0.5 else -1
	var x := rng.randf_range(camera - BEFORE + 8.0, camera + AFTER - 8.0)
	var state := WALK
	var alpha := 1.0
	var y := rng.randf_range(walk.x, walk.y)
	var lane := y
	if not anywhere:
		var doors: Array = _doors.filter(func(at): return at > camera + 10.0 and at < camera + Map.SEEN.x - 10.0)
		if side == 0 and not doors.is_empty() and rng.randf() < 0.12:
			x = doors[rng.randi() % doors.size()]   # comes out of a house
			y = Map.GROUND + 1.0
			state = LEAVE
			alpha = 0.0
		else:
			# mostly walking towards what the player sees
			var from_left := rng.randf() < 0.5
			x = camera - rng.randf_range(24.0, BEFORE - 6.0) if from_left \
				else camera + Map.SEEN.x + rng.randf_range(24.0, AFTER - Map.SEEN.x - 6.0)
			dir = 1 if from_left else -1
			if rng.randf() < 0.15:
				dir = -dir
	var hurry := rng.randf()
	person["speed"] = rng.randf_range(HURRY + 4.0, 68.0) if hurry < 0.2 else \
		rng.randf_range(14.0, 21.0) if hurry > 0.82 else rng.randf_range(23.0, 36.0)
	person["active"] = true
	person["state"] = state
	person["side"] = side
	person["dir"] = dir
	person["x"] = x
	person["y"] = y
	person["lane"] = lane
	person["alpha"] = alpha
	person["cross"] = -1
	person["skip"] = Map.crossing_at(x)
	person["think"] = rng.randf_range(1.0, 9.0)
	person["timer"] = 0.0
	person["anim"] = ""
	var kind: String = EXTRAS[rng.randi() % EXTRAS.size()]
	person["kind"] = kind
	var extra: Sprite2D = person["extra"]
	extra.visible = kind != ""
	if kind != "":
		extra.texture = _extras[kind]
	person["shadow"].visible = Effects.on("blob_shadows")
	var sprite: AnimatedSprite2D = person["sprite"]
	sprite.speed_scale = clampf(person["speed"] / 30.0, 0.6, 1.8)
	person["node"].visible = true
	if _at_alley(person):
		person["y"] = maxf(person["y"], ALLEY_LANE)
	_show(person)
	if anywhere and rng.randf() < 0.2 and not _at_alley(person):
		_pause(person)
		_show(person)


func _act(person: Dictionary, delta: float) -> void:
	match person["state"]:
		WALK:
			person["x"] += person["dir"] * person["speed"] * delta
			var lane: float = person["lane"]
			if _at_alley(person):
				lane = maxf(lane, ALLEY_LANE)    # the mouth of the alley stays open
			elif person["side"] == 0 and lane > avoid.y - 8.0 and absf(person["x"] - avoid.x) < 30.0:
				lane = maxf(Map.FAR_WALK.x, avoid.y - 10.0)
			person["y"] = move_toward(person["y"], lane, 26.0 * delta)
			_consider_crossing(person)
			person["think"] -= delta
			if person["think"] <= 0.0 and person["state"] == WALK:
				person["think"] = rng.randf_range(2.5, 10.0)
				var wish := rng.randf()
				if person["speed"] < HURRY and wish < 0.4 and not _at_alley(person):
					_pause(person)
				elif person["side"] == 0 and wish > 0.8:
					for at: float in _doors:
						if absf(at - person["x"]) < 24.0:
							person["door"] = at
							person["state"] = ENTER
							break
		PAUSE:
			person["timer"] -= delta
			if person["timer"] <= 0.0:
				person["state"] = WALK
		TO_KERB:
			var kerb := Map.ROAD_TOP - 1.5 if person["side"] == 0 else Map.ROAD_BOTTOM + 3.0
			person["y"] = move_toward(person["y"], kerb, 26.0 * delta)
			if is_equal_approx(person["y"], kerb):
				person["state"] = WAIT
				person["timer"] = 16.0
		WAIT:
			person["timer"] -= delta
			var index: int = person["cross"]
			var target := rng.randf_range(Map.NEAR_WALK.x, Map.NEAR_WALK.y) if person["side"] == 0 \
				else rng.randf_range(Map.FAR_WALK.x + 8.0, Map.FAR_WALK.y)
			var needed := (Map.ROAD_BOTTOM - Map.ROAD_TOP + 6.0) / _crossing_speed(person) + 0.4
			if traffic.walk_left(index) >= needed and traffic.clear(index):
				person["state"] = CROSS
				person["target"] = target
				traffic.people[index] += 1
			elif person["timer"] <= 0.0:
				person["state"] = WALK
		CROSS:
			person["y"] = move_toward(person["y"], person["target"], _crossing_speed(person) * delta)
			if is_equal_approx(person["y"], person["target"]):
				traffic.people[person["cross"]] -= 1
				person["side"] = 1 - int(person["side"])
				person["lane"] = person["y"]
				person["skip"] = person["cross"]
				person["state"] = WALK
				crossings_made += 1
		ENTER:
			if absf(person["x"] - person["door"]) > 0.5:
				person["x"] = move_toward(person["x"], person["door"], person["speed"] * delta)
				person["dir"] = 1 if person["door"] > person["x"] else -1
			elif person["y"] > Map.GROUND + 1.0:
				person["y"] = move_toward(person["y"], Map.GROUND + 1.0, 24.0 * delta)
			else:
				person["alpha"] -= FADE * delta
				if person["alpha"] <= 0.0:
					_remove(person)
					return
		LEAVE:
			person["alpha"] = minf(1.0, person["alpha"] + FADE * delta)
			var step_out := Map.FAR_WALK.x + 6.0
			person["y"] = move_toward(person["y"], step_out, 20.0 * delta)
			if is_equal_approx(person["y"], step_out) and person["alpha"] >= 1.0:
				person["lane"] = rng.randf_range(Map.FAR_WALK.x, Map.FAR_WALK.y)
				person["state"] = WALK
	_show(person)


func _crossing_speed(person: Dictionary) -> float:
	return clampf(person["speed"], 26.0, 52.0)


func _consider_crossing(person: Dictionary) -> void:
	var index := Map.crossing_at(person["x"])
	if index < 0:
		person["skip"] = -1
		return
	if index == person["skip"] or absf(person["x"] - float(Map.CROSSINGS[index])) > Map.CROSS_HALF - 5.0:
		return
	person["skip"] = index    # one thought per zebra
	var near_crowd := people.filter(func(p): return p["active"] and p["side"] == 1).size()
	var chance := 0.45
	if person["side"] == 0 and near_crowd >= near_limit + 3:
		chance = 0.0    # the near pavement is narrow
	elif person["side"] == 1 and near_crowd > near_limit:
		chance = 0.75
	if rng.randf() < chance:
		person["cross"] = index
		person["state"] = TO_KERB


func _at_alley(person: Dictionary) -> bool:
	return person["side"] == 0 and person["x"] > Map.ALLEY.position.x - 14.0 and person["x"] < Map.ALLEY.end.x + 14.0


## Stops for a moment: a chat with a neighbour, a cup of coffee, a shop window.
func _pause(person: Dictionary) -> void:
	person["state"] = PAUSE
	person["timer"] = rng.randf_range(1.2, 4.0)
	var wish := rng.randf()
	person["pose"] = "idle_up" if person["side"] == 0 and wish < 0.45 else "drink" if wish < 0.65 else "idle_down"
	for other in people:
		if other == person or not other["active"] or other["state"] != WALK or other["side"] != person["side"]:
			continue
		var apart: float = other["x"] - person["x"]
		if absf(apart) > 12.0 and absf(apart) < 40.0 and absf(other["y"] - person["y"]) < 8.0 and not _at_alley(other):
			other["state"] = PAUSE
			other["timer"] = person["timer"]
			other["pose"] = "idle_left" if apart > 0 else "idle_right"
			person["pose"] = "talk"
			break


## Moves the nodes of a person to where the simulation has put them.
func _show(person: Dictionary) -> void:
	var node: Node2D = person["node"]
	var sprite: AnimatedSprite2D = person["sprite"]
	node.position = Vector2(roundf(person["x"]), roundf(person["y"]))
	node.modulate.a = person["alpha"]
	var side_way := "left" if person["dir"] < 0 else "right"
	var anim := ""
	match person["state"]:
		WALK:
			anim = ("carry_" if person["speed"] >= HURRY and int(person["x"] * 0.01) % 3 == 0 else "walk_") + side_way
		PAUSE:
			anim = person.get("pose", "idle_down")
		TO_KERB:
			anim = "walk_down" if person["side"] == 0 else "walk_up"
		WAIT:
			anim = "idle_down" if person["side"] == 0 else "idle_up"
		CROSS:
			anim = "walk_down" if person["side"] == 0 else "walk_up"
		ENTER:
			anim = "walk_" + side_way if absf(person["x"] - person["door"]) > 0.5 else "walk_up"
		LEAVE:
			anim = "walk_down"
	if anim != person["anim"]:
		person["anim"] = anim
		sprite.play(anim)
	var kind: String = person["kind"]
	if kind == "":
		return
	var extra: Sprite2D = person["extra"]
	var bob := -1.0 if anim.begins_with("walk") and sprite.frame % 2 == 1 else 0.0
	var facing := -1.0 if anim.ends_with("left") else 1.0
	extra.flip_h = facing > 0.0 and kind == "cap"
	match kind:
		"hat", "cap":
			extra.position = Vector2(0, -25 + bob)
		"bag":
			extra.position = Vector2(-9 * facing, -7 + bob)
		_:
			# a backpack hides behind a person who looks at the viewer
			extra.position = Vector2(-6 * facing if anim.ends_with("left") or anim.ends_with("right") else 0.0, -10 + bob)
			extra.visible = not anim.ends_with("down") and anim != "talk" and anim != "drink"
