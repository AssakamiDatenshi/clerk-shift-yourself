extends Node
## Checks of the lunch queue and the counter game on every floor with lunch: the line on the
## floor, the rush of the colleagues, the hero early and late in the queue, Esc and the menu,
## closing time, the way back to the places, the game with all three meals.
## godot --headless --path . res://tests/check_lunch.tscn --quit-after 60000
## godot --path . res://tests/check_lunch.tscn --quit-after 60000 -- shots <folder>

const FloorMap := preload("res://scripts/floor_map.gd")
const LunchQueue := preload("res://scripts/lunch_queue.gd")
const LunchGame := preload("res://scripts/lunch_game.gd")
const LunchWindow := preload("res://scripts/lunch_window.gd")
const Lunch := preload("res://scripts/lunch.gd")
const KEYCODES := {"move_up": KEY_UP, "move_down": KEY_DOWN, "action": KEY_E, "pause": KEY_ESCAPE}
const STEP := 1.0 / 30.0
const SEEDS := 40        # runs whose floors are tried for a line
const RUSH_SEEDS := 5    # and for the whole rush

var failures: Array = []
var office: Node
var _sections := 0


func _ready() -> void:
	Stats.path = "user://agent_lunch_stats.json"
	SaveManager.path = "user://agent_lunch_run.json"
	Config.path = "user://agent_lunch_settings.json"
	_remove_files()
	Stats.load_stats()
	Texts.load_language("ru")
	Effects.load_choice()
	seed(7)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "shots":
		await _shots(args[1])
	else:
		_check_texts()
		await _check_games()
		await _check_intern()
		_check_lines()
		for level in range(Balance.LUNCH_FROM_LEVEL, GameState.positions.size()):
			await _check_floor(level)
		check(_sections == 3 + GameState.positions.size() - Balance.LUNCH_FROM_LEVEL,
			"only %d sections ran to the end (script error above?)" % _sections)
	_remove_files()
	for failure in failures:
		printerr("FAIL: " + failure)
	print("LUNCH CHECK: %s (%d failures)" % ["OK" if failures.is_empty() else "FAILED", failures.size()])
	Sound.quit_game(0 if failures.is_empty() else 1)


func _remove_files() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func check(condition: bool, what: String) -> bool:
	if not condition:
		failures.append(what)
	return condition


func frames(count: int = 2) -> void:
	for _i in count:
		await get_tree().process_frame


func tap(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEYCODES[action]
		event.physical_keycode = KEYCODES[action]
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


func _open(node: Variant) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion()


# ---------------------------------------------------------------- the office

## A new office on the floor of a level, driven by this check only.
func _enter(level: int, run_seed: int = 1) -> void:
	if is_instance_valid(office):
		office.free()
		await frames(1)
	GameState.run = GameState.fresh_run("Lunch")
	GameState.run["level"] = level
	GameState.run["seed"] = run_seed
	GameState.run["rep"] = 100 if level == 0 else int(GameState.positions[level].get("rep", 100))
	GameState.run["money"] = 2000
	GameState.run["suspicion"] = 40
	GameState.run["watch"] = "watch_chrono"
	GameState.run["watches"] = ["watch_chrono"]
	office = load("res://scenes/office.tscn").instantiate()
	add_child(office)
	office.set_process(false)


func _at(minutes: float) -> void:
	office.elapsed = Balance.DAY_SECONDS * (minutes - Balance.DAY_START) / float(Balance.DAY_END - Balance.DAY_START)


## One step of the office (and of the counter game).
func step(delta: float = STEP) -> void:
	office._process(delta)
	if _open(office.minigame):
		office.minigame.set_process(false)
		office.minigame._process(delta)


func run_until(done: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		if done.call():
			return true
		step()
		left -= STEP
	return done.call()


## Everybody who may queue today (thieves do not).
func _colleagues() -> Array:
	return office.people.filter(func(employee): return not office.thieves.controls(employee))


## Puts the hero at the counter and presses the action key.
func _go_to_counter() -> void:
	office.player.pos = office.lunch_queue.line[0]
	var target: Dictionary = office.nearest()
	if not check(target.get("object", "") == "cafeteria" or target.get("kind", "") == "queue",
			"floor %d: the counter is not what the key would use: %s" % [office.level, target.get("label", "")]):
		return
	office.interact(target)


func _line_is_sound(map: FloorMap, found: Dictionary, tag: String) -> void:
	var cells: Array = found["cells"]
	var first: Vector2i = cells[0] - found["counter"]
	check(absi(first.x) + absi(first.y) == 1, tag + "the head is not beside the counter")
	check(map.objects.get(found["counter"], "") == "cafeteria", tag + "not a canteen cell")
	for i in cells.size():
		check(not map.is_solid(cells[i]), tag + "line through a taken cell %s" % cells[i])
		check(cells.find(cells[i]) == i, tag + "line crosses itself")
		if i > 0:
			var offset: Vector2i = cells[i] - cells[i - 1]
			check(absi(offset.x) + absi(offset.y) == 1, tag + "line is broken")
	check(cells[0] == map.spawn or not map.astar.get_point_path(map.spawn, cells[0]).is_empty(),
		tag + "the head cannot be reached")


# ---------------------------------------------------------------- sections

func _check_texts() -> void:
	for language in ["ru", "en"]:
		Texts.load_language(language)
		for dish in LunchGame.NAMES:
			check(Texts.t("lunch.dish." + dish) != "lunch.dish." + dish, language + ": no name of " + dish)
		for key in ["queue_prompt", "queue_status", "leave", "bonus_note", "bonus", "game.title", "game.note",
				"game.skip"]:
			check(not Texts.t("lunch." + key, {"n": 1, "a": 1, "b": 2, "rep": 1}).contains("{"),
				language + ": placeholder left in lunch." + key)
	Texts.load_language("ru")
	for meal in Balance.LUNCH_DISHES:
		for dish in Balance.LUNCH_DISHES[meal]:
			check(LunchGame.NAMES.has(dish), "unknown dish " + dish)
	check(Lunch.bonus_rep(0.0) == 0 and Lunch.bonus_rep(1.0) == Balance.LUNCH_BONUS_REP, "bonus ends")
	check(Lunch.bonus_rep(Balance.LUNCH_BONUS_FROM) == Balance.LUNCH_BONUS_REP_MIN, "bonus threshold")


## The counter game alone: flawless by the hint, idle, and grabbing everything.
func _check_games() -> void:
	for meal in Balance.LUNCH_DISHES:
		for way in ["best", "idle", "greedy"]:
			for attempt in 15:
				GameState.run = GameState.fresh_run("Lunch")
				var window := LunchWindow.new()
				add_child(window)
				window.set_process(false)
				window.setup_lunch(meal)
				var outcome := {"done": false, "quality": -1.0}
				window.finished.connect(func(success: bool):
					outcome["done"] = success
					outcome["quality"] = window.quality())
				var seconds := 0.0
				var game: RefCounted = window.game
				var mistook := false
				while _open(window) and seconds < 20.0:
					var key: String = window.hint() if way == "best" else ""
					if way == "greedy":  # take whatever comes by, on whichever shelf
						for dish in window.game.dishes:
							if not dish["taken"] and absf(window.game.x_of(dish) - LunchGame.TRAY_X) < 10.0:
								key = "action" if dish["shelf"] == window.game.shelf \
									else "move_up" if dish["shelf"] < window.game.shelf else "move_down"
					if key != "":
						window.press(key)
					mistook = game.dishes.any(func(dish): return dish["taken"] and not dish["mine"])
					window._process(1.0 / 60.0)
					seconds += 1.0 / 60.0
				var tag := "game %s, %s #%d: " % [meal, way, attempt]
				check(outcome["done"], tag + "did not finish")
				check(seconds > 1.0 and seconds < 12.0, tag + "took %.1f s" % seconds)
				if way == "best":
					check(outcome["quality"] > 0.999, tag + "quality %.2f" % outcome["quality"])
				elif way == "idle":
					check(outcome["quality"] == 0.0, tag + "quality for nothing")
				else:
					check(outcome["quality"] < 0.999 or not mistook, tag + "a foreign dish cost nothing")
				if is_instance_valid(window):
					window.free()
	await frames(1)
	_sections += 1


func _check_intern() -> void:
	await _enter(0)
	_at(Balance.LUNCH_START + 1)
	for _i in 60:
		step()
	check(office.lunch_queue.members.is_empty() and not office.lunch_queue.can_join(), "intern: a queue")
	_sections += 1


## A line can be found on the floors of many runs.
func _check_lines() -> void:
	for level in range(Balance.LUNCH_FROM_LEVEL, GameState.positions.size()):
		var shortest := 999
		for run_seed in SEEDS:
			GameState.run = GameState.fresh_run("Lunch")
			GameState.run["level"] = level
			GameState.run["seed"] = run_seed * 7919 + 1
			var map := FloorMap.new()
			map.load_floor(GameState.position_floor(level))
			for person in load("res://scripts/staff.gd").alive(level):
				if person["spot"] != "walk":
					map.block(person["cell"])
			var need := ceili((load("res://scripts/staff.gd").alive(level).size() + 1) * LunchQueue.SPACING / 32.0) + 1
			var found := LunchQueue.find_line(map, need)
			var tag := "level %d seed %d: " % [level, run_seed]
			if check(not found.is_empty(), tag + "no line"):
				_line_is_sound(map, found, tag)
				shortest = mini(shortest, found["cells"].size())
				check(found["cells"].size() >= need, tag + "short line %d of %d" % [found["cells"].size(), need])
		print("level %d: shortest line %d cells" % [level, shortest])
	_sections += 1


func _check_rush(level: int, run_seed: int) -> void:
	var tag := "level %d seed %d: " % [level, run_seed]
	# ---- the rush and the way back, without the hero
	await _enter(level, run_seed)
	var queue: RefCounted = office.lunch_queue
	if not check(not queue.line.is_empty(), tag + "no line on the floor"):
		return
	var homes := {}
	var walkers := {}
	_at(Balance.LUNCH_START - 2)
	step()
	check(queue.members.is_empty() and not queue.can_join(), tag + "queue before lunch")
	for employee in office.people:
		walkers[employee] = employee.walker
		homes[employee] = employee.pos
	# far from everybody: a colleague with business for an idle hero rightly waits beside him
	office.player.pos = Vector2(-1000, -1000)
	_at(Balance.LUNCH_START)
	step()
	check(queue.members.size() == _colleagues().size(), tag + "not everybody was called")
	for thief in office.thieves.crew:
		check(not queue.members.any(func(member): return member["who"] == thief["who"]), tag + "a thief queues")
	var longest := 0
	var apart := true
	var arrived := {}
	var seconds := 0.0
	while seconds < 40.0 and not queue.members.is_empty():
		step()
		seconds += STEP
		longest = maxi(longest, queue.order.size())
		for member in queue.members:
			if member["state"] == "wait":
				homes[member["who"]] = member["who"].pos
		for i in queue.order.size():
			arrived[queue.order[i]["who"]] = true
			if i > 0 and queue.order[i]["s"] - queue.order[i - 1]["s"] < queue.spacing * 0.5:
				apart = false
	check(arrived.size() == _colleagues().size(), tag + "only %d of %d stood in the line" % [arrived.size(),
		_colleagues().size()])
	check(longest >= 3, tag + "never a visible queue (%d)" % longest)
	check(apart, tag + "people standing inside each other")
	check(queue.members.is_empty(), tag + "not everybody got back")
	for employee in _colleagues():
		check(employee.walker == walkers[employee], tag + employee.info["id"] + " does not sit down again")
		if not employee.walker:
			check(employee.pos.distance_to(homes[employee]) < 1.0, tag + employee.info["id"] + " not at his desk")
			check(office.map.is_solid(office.map.cell_of(employee.pos)), tag + "a seat is free")
	print("%sline %d cells, spacing %.0f, longest queue %d, all back after %.1f s (window %.1f s)" % [tag,
		queue.line.size(), queue.spacing, longest, seconds,
		Balance.DAY_SECONDS * (Balance.LUNCH_END - Balance.LUNCH_START) / float(Balance.DAY_END - Balance.DAY_START)])


func _check_floor(level: int) -> void:
	var tag := "level %d: " % level
	for run_seed in range(1, RUSH_SEEDS + 1):
		await _check_rush(level, run_seed)
	var queue: RefCounted
	_print_plan(level)

	# ---- the early bird: nobody ahead, all three meals, the bonus
	for meal in ["good", "cheap", "tea"]:
		await _enter(level)
		queue = office.lunch_queue
		_at(Balance.LUNCH_START)
		step()
		var rep: int = GameState.run["rep"]
		var money: int = GameState.run["money"]
		_go_to_counter()
		check(queue.has_hero() and queue.ahead() == 0, tag + "the first one has people ahead")
		check(run_until(func(): return _open(office.modal), 3.0), tag + "no menu at the counter")
		await frames(1)
		if meal != "good":
			await tap("move_down")
		if meal == "tea":
			await tap("move_down")
		await tap("action")
		if not check(office.lunch.eaten and _open(office.minigame), tag + meal + ": no counter game"):
			continue
		check(GameState.run["money"] == money - Lunch.cost(meal), tag + meal + ": price")
		var base: int = GameState.run["rep"]
		var before: int = office.clock()
		var guard := 0
		while _open(office.minigame) and guard < 900:
			var key: String = office.minigame.hint()
			if key != "":
				office.minigame.press(key)
			if _open(office.minigame):
				step(1.0 / 60.0)
			guard += 1
		check(not _open(office.minigame), tag + "the game does not end")
		check(office.clock() > before, tag + "the clock stood during the game")
		check(GameState.run["rep"] >= base and base >= rep, tag + meal + ": reputation")
		check(not queue.has_hero() and not office.lunch.queued, tag + "still in the queue after lunch")
		check(GameState.run["suspicion"] == 40 + Balance.LUNCH_SUSPICION + Balance.LUNCH_BONUS_SUSPICION,
			tag + "suspicion %d" % GameState.run["suspicion"])
		_check_free(tag + "after lunch")
		office.use_object("cafeteria")
		check(_open(office.modal) and not queue.has_hero(), tag + "a second lunch")

	# ---- behind others: waiting, moving, Esc in the game
	await _enter(level)
	queue = office.lunch_queue
	_at(Balance.LUNCH_START)
	step()
	check(run_until(func(): return queue.order.size() >= 3, 12.0), tag + "no queue to join")
	_go_to_counter()
	var first: int = queue.ahead()
	check(first >= 3, tag + "joined with %d ahead" % first)
	check(office.nearest().get("kind", "") != "object", tag + "objects still used in the queue")
	var waited := 0.0
	var last := first
	var forward := true
	var clock: int = office.clock()
	while not _open(office.modal) and waited < 30.0:
		step()
		waited += STEP
		if queue.has_hero():
			forward = forward and queue.ahead() <= last
			last = queue.ahead()
			_check_free(tag + "walking in the queue")
	check(_open(office.modal), tag + "never served")
	check(forward and office.clock() > clock, tag + "the queue does not move")
	check(waited < first * Balance.LUNCH_SERVE_SECONDS + 5.0, tag + "waited %.1f s" % waited)
	print("%s%d ahead: waited %.1f s" % [tag, first, waited])
	await frames(1)
	var rep_before: int = GameState.run["rep"]
	await tap("action")
	check(_open(office.minigame), tag + "no game after waiting")
	var with_meal: int = GameState.run["rep"]
	await tap("pause")
	check(not _open(office.minigame) and not _open(office.modal), tag + "Esc does not leave the game")
	check(office.lunch.eaten and not queue.has_hero() and with_meal >= rep_before
		and GameState.run["rep"] == with_meal, tag + "a skipped game: lunch without bonus")

	# ---- leaving: Esc in the queue, Esc in the menu, the menu option, a lost menu
	await _enter(level)
	queue = office.lunch_queue
	_at(Balance.LUNCH_START)
	step()
	run_until(func(): return queue.order.size() >= 2, 12.0)
	_go_to_counter()
	for _i in 4:
		step()
	await tap("pause")
	check(not queue.has_hero() and not office.lunch.queued and not _open(office.modal), tag + "Esc: still queued")
	_check_free(tag + "after Esc")
	step()
	await tap("pause")
	check(_open(office.modal), tag + "Esc no longer opens the pause menu")
	office.modal.free()
	for way in ["escape", "option", "lost"]:
		_at(Balance.LUNCH_START + 2)
		_go_to_counter()
		if not check(run_until(func(): return _open(office.modal), 25.0), tag + way + ": no menu"):
			break
		await frames(1)
		if way == "escape":
			await tap("pause")
		elif way == "option":
			await tap("move_up")  # the list wraps to its last line
			await tap("action")
		else:
			office.modal.queue_free()
			await frames(1)
			step()
		check(not queue.has_hero() and not _open(office.modal) and not office.lunch.eaten, tag + way + ": trapped")
		step()
		check(not _open(office.modal), tag + way + ": the menu came back")

	# ---- the window closes while he queues
	await _enter(level)
	queue = office.lunch_queue
	_at(Balance.LUNCH_START)
	step()
	run_until(func(): return queue.order.size() >= 3, 12.0)
	_go_to_counter()
	_at(Balance.LUNCH_END - 1)
	check(run_until(func(): return office.clock() >= Balance.LUNCH_END, 2.0), tag + "closing")
	step()
	check(queue.closed and queue.has_hero() and not office.lunch.missed, tag + "closing took the queued lunch")
	check(queue.members.all(func(member): return member["state"] in ["queued", "back"]), tag + "still arriving")
	check(run_until(func(): return _open(office.modal), 25.0), tag + "not served after closing")
	await frames(1)
	await tap("action")
	check(office.lunch.eaten, tag + "no lunch after closing")
	await tap("pause")
	office.player.pos = office.map.center(office.map.spawn)  # somebody with business would wait beside him
	check(run_until(func(): return queue.members.is_empty(), 25.0) and not office.lunch.missed,
		tag + "people left over after closing")

	# ---- leaving after closing time misses lunch; so does ending the day in the queue
	await _enter(level)
	queue = office.lunch_queue
	_at(Balance.LUNCH_START)
	step()
	run_until(func(): return queue.order.size() >= 3, 12.0)
	_go_to_counter()
	_at(Balance.LUNCH_END + 1)
	step()
	await tap("pause")
	step()
	check(office.lunch.missed and not queue.has_hero(), tag + "left after closing: not missed")
	office.use_object("cafeteria")
	check(_open(office.modal), tag + "late: no word from the counter")
	await _enter(level)
	_at(Balance.LUNCH_START + 1)
	step()
	_go_to_counter()
	office.end_day()
	check(office.lunch.missed and not office.lunch.eaten, tag + "day ended in the queue")

	# ---- the end of a queue is as good as the counter
	await _enter(level)
	queue = office.lunch_queue
	_at(Balance.LUNCH_START)
	step()
	run_until(func(): return queue.order.size() >= 4, 12.0)
	office.player.pos = queue.tail_point()
	var near: Dictionary = office.nearest()
	if near.get("kind", "") == "queue" or near.get("object", "") == "cafeteria":
		office.interact(near)
		check(queue.has_hero(), tag + "cannot join at the end")
	else:
		check(near.get("kind", "") == "person", tag + "nothing to do at the end of the queue")
	_sections += 1


func _check_free(tag: String) -> void:
	check(office.map.rect_free(Rect2(office.player.pos + Vector2(-9, 0), Vector2(18, 12))),
		tag + ": the hero is inside furniture at %s" % office.player.pos)


## Which kind of floor the other checks of this level ran on.
func _print_plan(level: int) -> void:
	var map := FloorMap.new()
	GameState.run = GameState.fresh_run("Lunch")
	GameState.run["level"] = level
	GameState.run["seed"] = 1
	map.load_floor(GameState.position_floor(level))
	print("level %d: %s floor" % [level, "random" if map.get("generated") == true else "hand-made"])


# ---------------------------------------------------------------- pictures

func _save(folder: String, what: String) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(640, 360, Image.INTERPOLATE_NEAREST)
	image.save_png(folder.path_join(what + ".png"))


func _shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for language in ["ru", "en"]:
		Texts.load_language(language)
		for level in range(Balance.LUNCH_FROM_LEVEL, GameState.positions.size()):
			if language == "en" and level != 1:
				continue
			await _enter(level)
			var queue: RefCounted = office.lunch_queue
			_at(Balance.LUNCH_START)
			step()
			run_until(func(): return queue.order.size() >= 4, 12.0)
			_go_to_counter()
			for _i in 45:
				step()
			await _save(folder, "%s_%d_queue" % [language, level])
			if level != 1:
				continue
			run_until(func(): return _open(office.modal), 25.0)
			await frames(20)
			await _save(folder, "%s_%d_menu" % [language, level])
			await tap("action")
			var taken := 0
			while _open(office.minigame) and taken < 2:
				var key: String = office.minigame.hint()
				if key != "":
					office.minigame.press(key)
				step(1.0 / 60.0)
				taken = office.minigame.count if _open(office.minigame) else 9
			for _i in 12:
				step(1.0 / 60.0)
			await _save(folder, "%s_%d_game" % [language, level])
			var guard := 0
			while _open(office.minigame) and guard < 900:
				var key: String = office.minigame.hint()
				if key != "":
					office.minigame.press(key)
				step(1.0 / 60.0)
				guard += 1
			for _i in 10:
				step()
			await _save(folder, "%s_%d_after" % [language, level])
