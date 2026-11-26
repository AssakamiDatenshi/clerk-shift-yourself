extends Node
## A bot plays real working days in the real office by pressing keys: walks along the floor,
## talks, takes assignments, plays the sorting game. Checks the balance simulator in the game.
## godot --headless --path . res://tests/walkthrough.tscn -- [level 0..4] [days]
## With a folder as the third argument (run without --headless) it plays one day through the
## real scenes - office, evening street, bar, home, next morning - and saves screenshots there.
## Runs SPEED times faster than real time (game time and the bot are scaled together).

# a person, not a machine: looks around before going, hesitates before pressing
const ORIENT := 0.9       # seconds to choose where to go next and find the arrow
const REACT := 0.5        # pause before pressing the action button
const KEY_PAUSE := 0.55   # seconds per press in a mini-game
const HOLD := 3           # tasks carried at once
const SPEED := 4.0
const ARROW_KEYS := {"move_left": KEY_LEFT, "move_up": KEY_UP, "move_down": KEY_DOWN, "move_right": KEY_RIGHT}

var office: Node
var held: Dictionary = {}
var plan: Dictionary = {}  # the goal the bot is walking to; kept until it is reached or lost
var _last_pos := Vector2.ZERO
var _last_move := 0.0
var stuck := 0
var shots := ""            # folder for screenshots in the full-day mode


func _ready() -> void:
	Stats.path = "user://walk_stats.json"
	SaveManager.path = "user://walk_run.json"
	Stats.load_stats()
	Effects.path = "user://test_settings.json"
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = SPEED
	var args := OS.get_cmdline_user_args()
	var level := int(args[0]) if args.size() > 0 else 0
	var days := int(args[1]) if args.size() > 1 else 2
	if args.size() > 2:
		shots = args[2]
		await _full_day()
		return
	var total_done := 0
	var total_appeared := 0
	for day in days:
		GameState.new_run("Bot")
		GameState.run["level"] = level
		office = load("res://scenes/office.tscn").instantiate()
		add_child(office)
		await _wait(0.2)
		await _play_day()
		var tasks: RefCounted = office.tasks
		total_done += tasks.done
		total_appeared += tasks.appeared
		plan = {}
		print("day %d: appeared %d, done %d, late or unfinished %d, share %d%%" % [day + 1,
			tasks.appeared, tasks.done, GameState.run["counters"]["late"] + GameState.run["counters"]["failed"],
			roundi(100.0 * tasks.done / maxi(1, tasks.appeared))])
		office.queue_free()
		await _wait(0.2)
	print("WALKTHROUGH floor %d: done %d of %d (%d%%), stuck %d times" % [level + 1, total_done, total_appeared,
		roundi(100.0 * total_done / maxi(1, total_appeared)), stuck])
	for file in [Stats.path, SaveManager.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _send(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_send(code, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_send(code, false)
	await get_tree().process_frame


func _hold(code: Key) -> void:
	for other in held.keys():
		if other != code:
			_send(other, false)
			held.erase(other)
	if code != KEY_NONE and not held.has(code):
		_send(code, true)
		held[code] = true


func _window(node: Variant) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion()


func _play_day() -> void:
	# watchdog: a day must not take much longer than its length in real time
	var deadline := Time.get_ticks_msec() + int(Balance.DAY_SECONDS * 3000.0 / SPEED)
	var report := 25.0
	while not office.day_over:
		if shots != "" and office.elapsed >= report:
			await _shot("day_%d" % int(report))
		if office.elapsed >= report:
			report += 25.0
			print("  t=%.0f done %d active %d" % [office.elapsed, office.tasks.done, office.tasks.active.size()])
		if Time.get_ticks_msec() > deadline:
			var window := "none"
			if _window(office.modal):
				window = str(office.modal.find_children("*", "VBoxContainer", true, false)[0].options.map(
					func(option): return option["text"]))
			printerr("FAIL: the day hangs at t=%.1f, dialog %s, mini-game %s, goal %s, nearest %s" % [office.elapsed,
				window, _window(office.minigame), _goal(), office.nearest().get("label", "-")])
			get_tree().quit(1)
			return
		if _window(office.minigame):
			_hold(KEY_NONE)
			await _wait(KEY_PAUSE)
			if _window(office.minigame):
				var game: Node = office.minigame
				if game.mode == "sort":
					await _tap(ARROW_KEYS[game.SORT_KEYS[game.current]])
				elif game.mode == "report":
					await _tap(ARROW_KEYS[game.sequence[game.count]])
				else:
					while _window(game) and (game.marker < game.zone or game.marker > game.zone + game.zone_width()):
						await get_tree().process_frame
					if _window(game):
						game.press("action")  # the key itself would arrive a few frames late
			continue
		if _window(office.modal):
			# the first option of a conversation with an offer is "take it"; otherwise leave
			var menu: Node = office.modal.find_children("*", "VBoxContainer", true, false)[0]
			var first := str(menu.options[0]["text"])
			if first == Texts.t("decision.bonus"):
				menu.index = 1
			elif not first.begins_with(Texts.t("talk.take")):
				menu.index = menu.options.size() - 1
			await _wait(0.1)
			await _tap(KEY_E)
			continue
		if not _still_valid():
			plan = _goal()
			if not plan.is_empty():
				_hold(KEY_NONE)
				await _wait(ORIENT)
			_last_move = office.elapsed
		if plan.is_empty() or office.day_over:
			_hold(KEY_NONE)
			await _wait(0.25)
			continue
		if plan.has("person"):
			plan["cell"] = office.map.cell_of(_employee(plan["person"]).pos)  # walkers move
		if office.player.pos.distance_to(_last_pos) > 6.0:
			_last_pos = office.player.pos
			_last_move = office.elapsed
		elif office.elapsed - _last_move > 3.0:
			stuck += 1
			print("  stuck at t=%.0f cell %s pos %s goal %s nearest %s" % [office.elapsed,
				office.map.cell_of(office.player.pos), office.player.pos.round(), plan,
				office.nearest().get("label", "-")])
			_last_move = office.elapsed
			plan = {}
			continue
		await _go(plan)
	_hold(KEY_NONE)


func _employee(id: String) -> RefCounted:
	for employee in office.people:
		if employee.info["id"] == id:
			return employee
	return null


## Where to go now: {"cell"} plus what the action button should hit there.
func _goal() -> Dictionary:
	var here: Vector2i = office.map.cell_of(office.player.pos)
	var best: Dictionary = {}
	var best_slack := INF
	for task in office.tasks.active:
		var goal := _step_goal(task, here)
		goal["task"] = task
		goal["step"] = task["step"]
		var slack: float = task["time_left"] - _seconds(here, goal["cell"]) * (task["steps"].size() - task["step"])
		if slack > -1.0 and slack < best_slack:
			best_slack = slack
			best = goal
	if office.tasks.active.size() < HOLD:
		var nearest_time := INF
		var offer_goal: Dictionary = {}
		for offer in office.tasks.offers:
			var giver := _employee(offer["giver"])
			var seconds := _seconds(here, office.map.cell_of(giver.pos))
			# people sit on blocked cells: estimate from the free cell next to them
			var beside := _beside(here, office.map.cell_of(giver.pos))
			var after := _seconds(beside, _step_goal(offer, beside)["cell"])
			if after * offer["steps"].size() > offer["time"] * 0.75:
				continue
			if seconds < nearest_time and (best.is_empty() or seconds < best_slack * 0.5):
				nearest_time = seconds
				offer_goal = {"cell": office.map.cell_of(giver.pos), "person": offer["giver"], "offer": offer}
		if not offer_goal.is_empty() and (best.is_empty() or nearest_time < 5.0):
			return offer_goal
	if best.is_empty() and not office.tasks.active.is_empty():
		var task: Dictionary = office.tasks.active[0]
		best = _step_goal(task, here)
		best["task"] = task
		best["step"] = task["step"]
	return best


func _still_valid() -> bool:
	if plan.is_empty():
		return false
	if plan.has("offer"):
		return office.tasks.offers.has(plan["offer"]) and office.tasks.active.size() < Balance.MAX_ACTIVE
	return office.tasks.active.has(plan["task"]) and plan["task"]["step"] == plan["step"]


func _step_goal(task: Dictionary, from: Vector2i) -> Dictionary:
	var step: Dictionary = task["steps"][task["step"]]
	if step.has("person"):
		return {"cell": office.map.cell_of(_employee(step["person"]).pos), "person": step["person"]}
	var cells: Array = office.map.cells_of(step["object"]).filter(
		func(cell): return not office.map.path_to(from, cell).is_empty())
	cells.sort_custom(func(a, b): return office.map.path_to(from, a).size() < office.map.path_to(from, b).size())
	return {"cell": cells[0], "object": step["object"]}


## The cell where a walk to the target ends.
func _beside(from: Vector2i, target: Vector2i) -> Vector2i:
	var path: PackedVector2Array = office.map.path_to(from, target)
	return from if path.is_empty() else office.map.cell_of(path[path.size() - 1])


func _seconds(from: Vector2i, to: Vector2i) -> float:
	return maxi(0, office.map.path_to(from, to).size() - 1) * 32.0 / Balance.PLAYER_SPEED


func _in_reach(goal: Dictionary) -> bool:
	var target: Dictionary = office.nearest()
	if target.is_empty():
		return false
	if goal.has("person"):
		return target["kind"] == "person" and target["person"].info["id"] == goal["person"]
	return target["kind"] == "object" and target["object"] == goal["object"]


func _beside_goal(goal: Dictionary) -> bool:
	if office.nearest().is_empty():
		return false
	var at: Vector2 = _employee(goal["person"]).pos if goal.has("person") else office.map.center(goal["cell"])
	return office.player.pos.distance_to(at) <= Balance.INTERACT_RADIUS - 8.0


## Walks towards the goal one waypoint and presses the action button on arrival.
func _go(goal: Dictionary) -> void:
	if _in_reach(goal) or _beside_goal(goal):
		_hold(KEY_NONE)
		await _wait(REACT)
		if (_in_reach(goal) or _beside_goal(goal)) and not office.day_over:
			await _tap(KEY_E)
		return
	var path: PackedVector2Array = office.map.path_to(office.map.cell_of(office.player.pos), goal["cell"])
	if path.is_empty():
		_hold(KEY_NONE)
		await get_tree().process_frame
		return
	var point: Vector2 = path[1] if path.size() > 1 else path[0]
	# stand slightly above the centre so the feet stay inside the cell
	point.y -= 4.0
	var offset: Vector2 = point - office.player.pos
	if offset.length() < 3.0:
		offset = office.map.center(goal["cell"]) - office.player.pos
	if absf(offset.x) > absf(offset.y):
		_hold(KEY_RIGHT if offset.x > 0 else KEY_LEFT)
	else:
		_hold(KEY_DOWN if offset.y > 0 else KEY_UP)
	await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [shots, file])


func _scene(wanted: String) -> Node:
	for _i in 3000:
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/%s.tscn" % wanted) and current.is_node_ready():
			await _wait(0.8)
			return current
		await get_tree().process_frame
	printerr("FAIL: scene never appeared: " + wanted)
	get_tree().quit(1)
	return null


## Holds the right arrow until the hero stands at a place of the street.
func _stroll(street: Node, place: String) -> void:
	_hold(KEY_RIGHT)
	while street.nearby() != place:
		await get_tree().process_frame
	await _wait(0.1)
	_hold(KEY_NONE)


func _full_day() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	GameState.new_run("Артур")
	SaveManager.save_run()
	GameState.go("office")
	office = await _scene("office")
	await _shot("day_start")
	await _play_day()
	print("FULL DAY office: done %d of %d, quota %d, money %d, reputation %d" % [office.tasks.done,
		office.tasks.appeared, office.quota(), GameState.run["money"], GameState.run["rep"]])
	await _wait(0.5)
	await _shot("summary")
	await _tap(KEY_E)  # step outside
	var street := await _scene("night_street")
	await _stroll(street, "bar")
	await _shot("street_bar")
	var money: int = GameState.run["money"]
	await _tap(KEY_E)
	await _wait(0.3)
	await _tap(KEY_E)
	await _wait(0.3)
	print("FULL DAY bar: paid %d" % (money - int(GameState.run["money"])))
	await _stroll(street, "cars")
	await _shot("street_cars")
	await _stroll(street, "home")
	await _tap(KEY_E)
	await _wait(0.3)
	await _tap(KEY_E)  # sleep
	await _scene("morning")
	await _wait(2.0)
	await _shot("morning_after")
	await _tap(KEY_E)
	var next := await _scene("office")
	await _shot("day_two")
	print("FULL DAY OK: day %d began, warnings %d, save exists %s" % [GameState.run["day"], GameState.warnings(),
		SaveManager.has_save()])
	next.queue_free()
	for file in [Stats.path, SaveManager.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	get_tree().quit()
