extends Node
## Checks of the evening street. Headless: simulates several minutes of the crowd and the
## traffic and asserts that cars stay in their lanes and people leave the pavements only on a
## zebra; walks to every place with the arrow keys and E; goes through the transition after
## work. Windowed, with a folder: also saves pictures and measures the frame rate:
##   ... res://tests/check_street.tscn -- <folder>
## --quit-after is needed as for every check.

const Map := preload("res://scripts/street_map.gd")
const MINUTES := 4.0
const STEP := 1.0 / 30.0

var failures: Array = []
var folder := ""


func _ready() -> void:
	Config.path = "user://agent_street_settings.json"
	SaveManager.path = "user://agent_street_save.json"
	Stats.path = "user://agent_street_stats.json"
	Effects.load_choice()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		folder = args[0]
	reparent.call_deferred(get_tree().root)
	_run.call_deferred()


func check(ok: bool, text: String) -> bool:
	if not ok and not failures.has(text):
		failures.append(text)
		printerr("FAIL: " + text)
	return ok


func frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _run() -> void:
	await frames()
	get_tree().current_scene = null
	if folder != "":
		await _pictures()
		await _frame_rate()
	else:
		for quality in ["high", "medium"]:
			await _simulate(quality)
		await _reach()
		await _transition(0)
		await _transition(1)
		await _transition(3)
	for file in [Config.path, SaveManager.path, Stats.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("CHECK street: %s (%d failures)" % ["OK" if failures.is_empty() else "FAILED", failures.size()])
	Sound.quit_game(0 if failures.is_empty() else 1)


func _new_run(level: int, car: int) -> void:
	GameState.new_run("Артур")
	GameState.run["level"] = level
	GameState.run["money"] = 100000
	GameState.run["car"] = car
	GameState.run["car_model"] = "castellan" if car == 3 else ""


func _open(scene: String) -> Node:
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % scene)
	await get_tree().scene_changed
	await frames()
	return get_tree().current_scene


func _wait_for(scene: String, limit: float) -> Node:
	var until := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < until:
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/%s.tscn" % scene) and current.is_node_ready():
			await frames()
			return current
		await get_tree().process_frame
	check(false, "scene %s never appeared" % scene)
	return null


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_key(code, true)
	await frames(2)
	_key(code, false)
	await frames(2)


## Minutes of rush hour, the camera wandering along the whole street.
func _simulate(quality: String) -> void:
	Effects.set_quality(quality)
	_new_run(2, 0)
	var street := await _open("night_street")
	street.set_process(false)
	var view: Node = street.view
	var traffic: RefCounted = view.traffic
	var crowd: RefCounted = view.crowd
	var wanted: Dictionary = view.limits[quality]
	var camera := 0.0
	var way := 1.0
	var most := Vector2.ZERO
	var seen_sum := Vector2.ZERO
	var samples := 0
	var nodes: int = view.actors.get_child_count()
	for tick in int(MINUTES * 60.0 / STEP):
		# stands for a while, then walks on
		if int(tick * STEP / 20.0) % 2 == 1:
			camera += way * 95.0 * STEP
		if camera >= Map.WIDTH - Map.SEEN.x or camera <= 0.0:
			way = 1.0 if camera <= 0.0 else -1.0
			camera = clampf(camera, 0.0, Map.WIDTH - Map.SEEN.x)
		traffic.step(STEP, camera)
		crowd.step(STEP, camera)
		_verify(traffic, crowd)
		most = Vector2(maxf(most.x, crowd.active_count()), maxf(most.y, traffic.active_count()))
		if tick % 30 == 0:
			samples += 1
			for p in crowd.people:
				if p["active"] and p["x"] > camera and p["x"] < camera + Map.SEEN.x:
					seen_sum.x += 1
			for car in traffic.cars:
				if car["active"] and absf(car["x"] - camera - Map.SEEN.x / 2.0) < Map.SEEN.x / 2.0 + car["half"]:
					seen_sum.y += 1
	check(most.x <= wanted["pedestrians"] and most.y <= wanted["cars"], "limits exceeded on " + quality)
	check(view.actors.get_child_count() == nodes, "new nodes were made during the rush hour")
	check(crowd.crossings_made > 10, "people hardly ever cross: %d" % crowd.crossings_made)
	check(traffic.stops > 4, "cars hardly ever stop at a zebra: %d" % traffic.stops)   # random traffic
	check(seen_sum.x / samples > wanted["pedestrians"] * 0.35, "the pavements are empty on " + quality)
	check(seen_sum.y / samples > 1.0, "no cars to see on " + quality)
	print("SIM %s: %.0f min, people max %d (in view %.1f), cars max %d (in view %.1f), crossings %d, stops %d, horns %d" % [
		quality, MINUTES, most.x, seen_sum.x / samples, most.y, seen_sum.y / samples, crowd.crossings_made,
		traffic.stops, traffic.honks])
	Effects.set_quality("high")


func _verify(traffic: RefCounted, crowd: RefCounted) -> void:
	var lanes: Array = [[], []]
	for car in traffic.cars:
		if not car["active"]:
			continue
		var node: Node2D = car["node"]
		check(node.position.y == Map.LANES[car["lane"]] and Map.on_road(node.position.y),
			"a car left its lane or the road")
		check(node.scale.x == Map.LANE_DIRS[car["lane"]] and car["speed"] >= 0.0, "a car drives against the lane")
		lanes[car["lane"]].append(car)
	for lane: Array in lanes:
		lane.sort_custom(func(a, b): return a["x"] < b["x"])
		for i in range(1, lane.size()):
			check(lane[i]["x"] - lane[i - 1]["x"] >= lane[i]["half"] + lane[i - 1]["half"] - 0.5, "two cars overlap")
	var counted := [0, 0, 0, 0]
	for p in crowd.people:
		if not p["active"]:
			continue
		var y: float = p["y"]
		if p["state"] == crowd.CROSS:
			counted[p["cross"]] += 1
		if not Map.on_road(y):
			check((y >= Map.GROUND and y < Map.ROAD_TOP) or (y > Map.ROAD_BOTTOM and y <= Map.NEAR_WALK.y + 4.0),
				"a person is off the pavement: y %.1f state %d" % [y, p["state"]])
			continue
		var zebra := Map.crossing_at(p["x"])
		if not check(zebra >= 0 and p["state"] == crowd.CROSS, "a person is on the road outside a zebra"):
			continue
		for lane in 2:
			if absf(y - Map.LANES[lane]) > 5.0:
				continue
			for car: Dictionary in lanes[lane]:
				check(absf(car["x"] - p["x"]) >= car["half"] + 3.0, "a car drives through a person on a zebra")
	for i in 4:
		check(counted[i] == traffic.people[i], "the count of people on a zebra is wrong")


## Every place with the arrow keys and E, and up into the alley.
func _reach() -> void:
	_new_run(2, 0)
	var street := await _open("night_street")
	check(street.nearby() == "", "the evening starts right at an entrance")
	for place in street.PLACES:
		var id: String = place[0]
		var code := KEY_RIGHT if place[1] > street.pos.x else KEY_LEFT
		_key(code, true)
		var until := Time.get_ticks_msec() + 30000
		while street.nearby() != id and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		_key(code, false)
		await frames()
		if not check(street.nearby() == id, "cannot walk to " + id):
			continue
		if id == "alley":
			while absf(street.pos.x - place[1]) > 6.0 and Time.get_ticks_msec() < until:
				_key(code, true)
				await get_tree().process_frame
			_key(code, false)
			_key(KEY_UP, true)
			while street.pos.y > Map.ALLEY_DEPTH + 0.5 and Time.get_ticks_msec() < until:
				await get_tree().process_frame
			_key(KEY_UP, false)
			check(street.pos.y <= Map.ALLEY_DEPTH + 0.5, "cannot step into the alley")
			_key(KEY_LEFT, true)
			for i in 60:
				await get_tree().process_frame
			_key(KEY_LEFT, false)
			check(street.pos.x >= Map.ALLEY.position.x and street.pos.y < Map.HERO_WALK.x, "walked through the alley wall")
		await _tap(KEY_E)
		check(street.busy(), "nothing happens at " + id)
		if street.busy():
			street.modal.queue_free()
		await frames()
		if id == "alley":
			_key(KEY_DOWN, true)
			while street.pos.y < Map.START.y and Time.get_ticks_msec() < until:
				await get_tree().process_frame
			_key(KEY_DOWN, false)
			check(street.pos.y >= Map.HERO_WALK.x, "cannot leave the alley")
	# the two kerbs hold the hero outside the alley
	for code in [KEY_UP, KEY_DOWN]:
		_key(code, true)
		for i in 90:
			await get_tree().process_frame
		_key(code, false)
		check(street.pos.y >= Map.HERO_WALK.x and street.pos.y <= Map.HERO_WALK.y, "the hero left the pavement")
	print("REACH: all places visited")


## The transition after work, waited out and skipped.
func _transition(car: int) -> void:
	for skip in [false, true]:
		_new_run(1, car)
		var commute := await _open("commute")
		check(commute.driving == (car > 0), "wrong way home with car %d" % car)
		var from: float = commute.pos.x
		var began := Time.get_ticks_msec()
		if skip:
			await get_tree().create_timer(0.5).timeout
			check(commute.pos.x >= from, "the way home goes backwards")
			await _tap(KEY_E)
		var street := await _wait_for("night_street", 3.0 if skip else 12.0)
		if street:
			check(street.pos == Map.START, "the evening does not start where the walk ended")
		print("COMMUTE car %d%s: %.1f s" % [car, " skipped" if skip else "", (Time.get_ticks_msec() - began) / 1000.0])
	# beside another screen it must not change anything
	var current := get_tree().current_scene
	var extra: Node = load("res://scenes/commute.tscn").instantiate()
	add_child(extra)
	await frames()
	extra.finish()
	await frames()
	check(get_tree().current_scene == current, "a commute beside another screen took the game away")
	extra.queue_free()
	await frames()


# ---------------------------------------------------------------- windowed only

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(file + ".png"))


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _pictures() -> void:
	_new_run(2, 0)
	var street := await _open("night_street")
	await _seconds(2.0)
	await _shot("start")
	for spot in [["bar", 440.0], ["watch_cards", 710.0], ["barber_cars", 1250.0], ["alley", 1500.0], ["home", 1700.0]]:
		street.pos.x = spot[1]
		await _seconds(2.5)
		await _shot(spot[0])
	street.pos = Vector2(Map.place("alley")[1], Map.ALLEY_DEPTH)
	await _seconds(0.6)
	await _shot("alley_deep")
	_new_run(0, 0)
	Effects.set_quality("medium")
	street = await _open("night_street")
	street.pos.x = 620.0
	await _seconds(2.0)
	await _shot("medium_locked")
	Effects.set_quality("high")
	for car in [0, 1, 2, 3]:
		_new_run(1, car)
		await _open("commute")
		await _seconds(1.6)
		await _shot("commute_%d" % car)


func _frame_rate() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for quality in ["high", "medium"]:
		Effects.set_quality(quality)
		_new_run(2, 0)
		var started := Time.get_ticks_msec()
		var street := await _open("night_street")
		var loading := Time.get_ticks_msec() - started
		await _seconds(1.0)
		var times: Array = []
		var until := Time.get_ticks_msec() + 12000
		var last := Time.get_ticks_usec()
		_key(KEY_RIGHT, true)
		while Time.get_ticks_msec() < until:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		_key(KEY_RIGHT, false)
		var total := 0.0
		for t in times:
			total += t
		times.sort()
		print("FPS %s: average %.0f, 99%% of frames under %.1f ms, worst %.1f ms, scene opens in %d ms, people %d, cars %d" % [
			quality, times.size() / total * 1000.0, times[int(times.size() * 0.99)], times.back(), loading,
			street.view.crowd.active_count(), street.view.traffic.active_count()])
	Effects.set_quality("high")
