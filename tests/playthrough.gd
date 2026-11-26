extends Node
## A bot plays the whole game through the real scenes: menu, name, loading, every floor,
## the night street, saves, promotions and the finale. Uses real key events where it matters.
## godot --headless --path . res://tests/playthrough.tscn

const TASKS_PER_DAY := 9     # enough to meet every floor's quota
const MAX_DAYS := 60

var failures: Array = []
var days_per_level := [0, 0, 0, 0, 0]


func _ready() -> void:
	Stats.path = "user://play_stats.json"
	SaveManager.path = "user://play_run.json"
	Config.path = "user://play_settings.json"
	_remove_files()
	Stats.load_stats()
	# the player's own settings were read at startup: start from the defaults
	Texts.load_language(Config.get_value("language"))
	Effects.load_choice()
	_start.call_deferred()


func _remove_files() -> void:
	for file in [Stats.path, SaveManager.path, Config.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _start() -> void:
	# survive the scene changes
	reparent(get_tree().root)
	get_tree().current_scene = null
	GameState.go("menu")
	await _play()
	if failures.is_empty():
		await _second_run()
	_remove_files()
	# nothing may be left playing at exit
	for player in Sound.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	Sound.set_process(false)
	await frames(2)
	OS.delay_msec(150)
	await frames(2)
	for failure in failures:
		printerr("FAIL: " + failure)
	print("PLAYTHROUGH: %s, days per level %s" % ["OK" if failures.is_empty() else "FAILED", days_per_level])
	Sound.quit_game(0 if failures.is_empty() else 1)


func check(condition: bool, what: String) -> bool:
	if not condition:
		failures.append(what)
	return condition


func frames(count: int = 3) -> void:
	for _i in count:
		await get_tree().process_frame


## Waits for a scene by file name and returns it.
func scene(wanted: String) -> Node:
	for _i in 900:
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/%s.tscn" % wanted) and current.is_node_ready():
			await frames()
			return current
		await get_tree().process_frame
	var now := get_tree().current_scene.scene_file_path if get_tree().current_scene else "nothing"
	failures.append("scene %s never appeared, now: %s" % [wanted, now])
	return null


func key(code: Key, pressed: bool, unicode: int = 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	event.pressed = pressed
	Input.parse_input_event(event)


func tap(code: Key, unicode: int = 0) -> void:
	key(code, true, unicode)
	await frames(2)
	key(code, false)
	await frames(2)


func menu_of(node: Node) -> Node:
	var menus := node.find_children("*", "VBoxContainer", true, false).filter(
		func(menu): return not menu.get_parent().is_queued_for_deletion() and menu.is_visible_in_tree())
	return null if menus.is_empty() else menus.back()


func _play() -> void:
	# menu -> new game -> name -> loading, all by keyboard
	if not await scene("menu"):
		return
	await tap(KEY_ENTER)
	if not await scene("name_input"):
		return
	for letter in "Max":
		await tap(KEY_A, letter.unicode_at(0))
	await tap(KEY_ENTER)
	var loading := await scene("loading")
	if not loading:
		return
	check(GameState.run["name"] == "Max", "typed name not stored: " + str(GameState.run["name"]))
	check(SaveManager.has_save(), "new run not saved")
	loading.time = 1.0
	await tap(KEY_SPACE)
	var office := await scene("office")
	if not office:
		return
	await _check_controls(office)
	var day := 0
	while day < MAX_DAYS:
		day += 1
		office = await scene("office")
		if not office:
			return
		days_per_level[GameState.level()] += 1
		await _work(office)
		if office.chair_ready():
			office.use_object("red_chair")
			break
		office.advance_time(Balance.DAY_SECONDS)
		if not check(office.day_over, "the day did not end"):
			return
		await frames()
		await tap(KEY_ENTER)  # "step outside"
		var street := await scene("night_street")
		if not street:
			return
		await _evening(street)
		if not await _morning():
			return
	var ending := await scene("ending")
	if not ending:
		return
	ending.time = ending.CREDITS
	await frames()
	check(int(Stats.data["finals"]) == 1, "finale not in statistics")
	check(not SaveManager.has_save(), "save left after the finale")
	await tap(KEY_ENTER)
	await scene("menu")


## Walking, talking and the pause menu with real keys.
func _check_controls(office: Node) -> void:
	var start: Vector2 = office.player.pos
	key(KEY_UP, true)
	await get_tree().create_timer(0.4).timeout
	key(KEY_UP, false)
	await frames()
	check(office.player.pos.y < start.y - 10.0, "arrow keys do not move the hero")
	var middle: Vector2 = office.player.pos
	key(KEY_S, true)  # back down: always free on any floor plan
	await get_tree().create_timer(0.3).timeout
	key(KEY_S, false)
	await frames()
	check(office.player.pos.y > middle.y + 10.0, "WASD does not move the hero")
	var person: RefCounted = office.people[0]
	office.player.pos = person.pos + Vector2(0, -24)
	await frames()
	await tap(KEY_E)
	check(office.busy(), "action key does not open a conversation")
	var menu := menu_of(office)
	if menu:
		menu.index = menu.options.size() - 1  # leave
		await tap(KEY_E)
	check(not office.busy(), "conversation does not close")
	await tap(KEY_ESCAPE)
	check(office.busy(), "no pause menu")
	await tap(KEY_ENTER)
	check(not office.busy(), "pause menu does not close")


func _work(office: Node) -> void:
	var finished := 0
	var guard := 0
	while finished < TASKS_PER_DAY and guard < 40:
		guard += 1
		var tasks: RefCounted = office.tasks
		if tasks.offers.is_empty():
			tasks.add_offer()
		var task: Dictionary = tasks.offers[0]
		if not tasks.take(task):
			break
		var steps := 0
		while tasks.active.has(task) and steps < 8:
			steps += 1
			var step: Dictionary = tasks.step_of(task)
			if step.has("person"):
				var targets: Array = office.people.filter(func(e): return e.info["id"] == step["person"])
				if not check(not targets.is_empty(), "task points at a missing person"):
					return
				office.interact({"kind": "person", "person": targets[0]})
			else:
				office.use_object(step["object"])
				var game: Variant = office.minigame
				if is_instance_valid(game) and not game.is_queued_for_deletion():
					while not game.is_queued_for_deletion():
						if game.mode == "sort":
							game.press(game.SORT_KEYS[game.current])
						elif game.mode == "report":
							game.press(game.sequence[game.count])
						else:
							game.marker = game.zone + 0.01
							game.press("action")
				elif step.get("game", "") == "decision":
					menu_of(office.modal).choose()
			await frames(1)
		if not check(not tasks.active.has(task), "stuck on a task: " + str(task["type"])):
			return
		finished += 1
	check(finished >= mini(TASKS_PER_DAY, int(Balance.DAY_QUOTA[0])), "could not fill a working day")


func _evening(street: Node) -> void:
	# one elimination on the way up, as soon as the alley opens
	var wants := ["bar", "watch", "cards", "atelier"]
	if GameState.level() == 1 and GameState.run["counters"]["kills"] == 0:
		wants.append("alley")
	for place in street.PLACES:
		var id: String = place[0]
		if not wants.has(id) or not street.is_open(id):
			continue
		street.pos.x = place[1]
		await frames()
		await tap(KEY_E)
		if not check(street.busy(), "nothing happens at " + id):
			continue
		var menu := menu_of(street)
		menu.choose()  # first affordable option (or "back")
		await frames()
		if id == "alley" and street.busy():
			menu = menu_of(street)
			menu.index = 1
			menu.choose()
			street.dim = 0.0
		await frames()
		if street.busy():
			menu_of(street).choose()
		await frames()
	street.pos.x = street.PLACES.back()[1]
	await frames()
	await tap(KEY_E)
	await tap(KEY_ENTER)  # go to sleep


## Morning, then roulette and promotion screens if they come.
func _morning() -> bool:
	if not await scene("morning"):
		return false
	var saved: Dictionary = GameState.run.duplicate(true)
	check(SaveManager.load_run() and GameState.run["day"] == saved["day"] and GameState.run["money"] == saved["money"] \
		and GameState.run["level"] == saved["level"] and GameState.run["counters"] == saved["counters"],
		"the morning save differs from the run")
	await tap(KEY_ENTER)
	for _i in 4:
		var next := GameState.after_morning()
		if next == "roulette":
			var roulette := await scene("roulette")
			if not roulette:
				return false
			roulette.spin(0.0)  # "nothing"
			roulette.time = roulette.SPIN_SECONDS - 0.01
			await frames(10)
			await tap(KEY_ENTER)
			continue
		await frames(10)
		var current := get_tree().current_scene
		if current and current.scene_file_path.ends_with("/promotion.tscn"):
			await frames()
			await tap(KEY_ENTER)
			continue
		break
	return true


## Chooses the option with this text in the topmost menu of the current screen, by key.
func pick(text_key: String) -> bool:
	var node := get_tree().current_scene
	var menu := menu_of(node)
	var wanted := Texts.t(text_key)
	if menu:
		for i in menu.options.size():
			if str(menu.options[i]["text"]) == wanted:
				menu.index = i
				await tap(KEY_ENTER)
				return true
	failures.append("no option %s on %s" % [text_key, node.scene_file_path])
	return false


## Two keys of the action button in the same frame, as hurried players press them.
func mash() -> void:
	key(KEY_ENTER, true)
	key(KEY_SPACE, true)
	await frames(2)
	key(KEY_ENTER, false)
	key(KEY_SPACE, false)
	await frames(2)


func _select(node: Node, text_key: String) -> void:
	var menu := menu_of(node)
	for i in menu.options.size():
		if str(menu.options[i]["text"]) == Texts.t(text_key):
			menu.index = i


## From the loading screen into the office.
func _skip_loading() -> Node:
	var loading := await scene("loading")
	if not loading:
		return null
	loading.time = 1.0
	await tap(KEY_SPACE)
	return await scene("office")


## Ends the day through the pause menu and waits for the summary.
func _end_day(office: Node) -> void:
	await tap(KEY_ESCAPE)
	await pick("office.pause_end_day")
	await pick("office.end_yes")
	check(office.day_over and office.busy(), "no summary after ending the day")


## Home to bed from the street, then the morning screen.
func _sleep(street: Node) -> Node:
	street.pos.x = street.PLACES.back()[1]
	await frames()
	await tap(KEY_E)
	await mash()
	return await scene("morning")


## After the finale, in the same process: a second run with every way out of it - the
## menu by day and by night, "continue", the roulette, dismissals and "start over".
func _second_run() -> void:
	var menu := await scene("menu")
	if not menu:
		return
	check(not SaveManager.has_save(), "second run: something to continue after the finale")
	var runs := int(Stats.data["runs"])
	# settings open and close in the main menu
	await pick("menu.settings")
	await pick("common.back")
	menu = await scene("menu")
	await pick("menu.new_game")
	if not await scene("name_input"):
		return
	for letter in "Zed":
		await tap(KEY_A, letter.unicode_at(0))
	await tap(KEY_ENTER)
	var office := await _skip_loading()
	if not office:
		return
	check(GameState.run["name"] == "Zed" and GameState.level() == 0 and GameState.run["day"] == 1
		and GameState.run["counters"]["tasks"] == 0 and GameState.run["dead"].is_empty(), "second run: old state left")
	check(int(Stats.data["runs"]) == runs + 1, "second run: counted wrongly")
	# settings from the pause menu of the office, then quit in the middle of the day
	await tap(KEY_ESCAPE)
	await pick("menu.settings")
	await pick("common.back")
	await pick("office.pause_resume")
	check(not office.busy(), "pause menu stays after the settings")
	GameState.run["money"] = 77
	await tap(KEY_ESCAPE)
	await pick("office.pause_quit")
	if not await scene("menu"):
		return
	await pick("menu.continue")
	if not await scene("morning"):
		return
	check(GameState.run["money"] == 0 and GameState.run["name"] == "Zed", "continue: not the morning save")
	await tap(KEY_ENTER)
	office = await scene("office")
	if not office:
		return
	# a day below the norm, quit in the middle of the night: the warning stays
	await _end_day(office)
	await tap(KEY_ENTER)
	var street := await scene("night_street")
	if not street:
		return
	await tap(KEY_ESCAPE)
	await pick("menu.settings")
	await pick("common.back")
	check(not street.busy(), "street: the settings do not close")
	await tap(KEY_ESCAPE)
	await pick("office.pause_quit")
	if not await scene("menu"):
		return
	await pick("menu.continue")
	if not await scene("morning"):
		return
	check(GameState.warnings() == 1 and GameState.run["day"] == 1, "continue after the night: warning or day")
	# the roulette for an intern: nothing, demotion at the bottom, dismissal
	for outcome in ["nothing", "demote", "fire"]:
		await tap(KEY_ENTER)
		office = await scene("office")
		if not office:
			return
		GameState.add_suspicion(Balance.SUSPICION_MAX)
		office.tasks.done = office.quota()
		await _end_day(office)
		await tap(KEY_ENTER)
		street = await scene("night_street")
		if not street:
			return
		var day: int = GameState.run["day"]
		if not await _sleep(street):
			return
		check(GameState.run["day"] == day + 1, "going home twice skips a day")
		await tap(KEY_ENTER)
		var roulette := await scene("roulette")
		if not roulette:
			return
		var share: Dictionary = roulette.share
		roulette.spin({"nothing": 0.0, "demote": share["nothing"] + share["demote"] * 0.5, "fire": 0.9999}[outcome])
		await tap(KEY_ESCAPE)
		roulette.time = roulette.SPIN_SECONDS - 0.01
		await get_tree().create_timer(0.2).timeout
		check(roulette.outcome == outcome, "roulette: wanted " + outcome)
		if outcome != "fire":
			await tap(KEY_ENTER)
			office = await scene("office")
			if not office:
				return
			check(GameState.level() == 0, "roulette: intern left the basement")
			await tap(KEY_ESCAPE)
			await pick("office.pause_quit")
			if not await scene("menu"):
				return
			await pick("menu.continue")
			if not await scene("morning"):
				return
			check(not GameState.run["roulette"], "roulette comes again after continue")
	# "start over" after the roulette fired the hero, pressed twice at once
	check(not SaveManager.has_save(), "save left after the roulette dismissal")
	runs = int(Stats.data["runs"])
	var fired := int(Stats.data["fired"])
	_select(get_tree().current_scene, "roulette.again")
	await mash()
	office = await _skip_loading()
	if not office:
		return
	check(int(Stats.data["runs"]) == runs + 1, "start over counted %d runs" % (int(Stats.data["runs"]) - runs))
	check(GameState.run["name"] == "Zed" and GameState.level() == 0 and GameState.warnings() == 0
		and SaveManager.has_save(), "start over after the roulette")
	# dismissal for warnings, "start over"
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	await _end_day(office)
	check(office.fired and not SaveManager.has_save() and int(Stats.data["fired"]) == fired + 1, "not fired")
	await tap(KEY_ESCAPE)
	_select(office, "roulette.again")
	await mash()
	office = await _skip_loading()
	if not office:
		return
	check(int(Stats.data["runs"]) == runs + 2 and GameState.run["name"] == "Zed" and GameState.warnings() == 0,
		"start over after the warnings")
	# dismissal again, to the menu: nothing to continue, a new game works
	GameState.run["warnings"] = Balance.MAX_WARNINGS - 1
	await _end_day(office)
	await pick("common.to_menu")
	menu = await scene("menu")
	if not menu:
		return
	check(not menu_of(menu).options.any(func(o): return o["text"] == Texts.t("menu.continue")),
		"continue offered after a dismissal")
	await pick("menu.stats")
	if not await scene("stats"):
		return
	await tap(KEY_ESCAPE)
	if not await scene("menu"):
		return
	check(Stats.data["history"][0]["name"] == "Zed" and Stats.data["history"][0]["result"] == "fired", "history")
	Stats.load_stats()
	check(int(Stats.data["runs"]) == runs + 2 and int(Stats.data["finals"]) == 1, "statistics not kept in the file")
	await pick("menu.new_game")
	if not await scene("name_input"):
		return
	await mash()
	if not await _skip_loading():
		return
	check(GameState.run["name"] == Texts.t("name.placeholder"), "empty name not replaced")
	check(int(Stats.data["runs"]) == runs + 3, "a new game pressed twice counted twice")
